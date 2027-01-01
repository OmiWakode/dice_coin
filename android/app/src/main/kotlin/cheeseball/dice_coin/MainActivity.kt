package cheeseball.dice_coin

import android.content.Context
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import kotlin.math.roundToInt
import kotlin.math.roundToLong

class MainActivity : FlutterActivity() {
    companion object {
        private const val HAPTICS_CHANNEL = "cheeseball.dice_coin/haptics"
        private const val PREFS_CHANNEL = "cheeseball.dice_coin/preferences"
        private const val PREFS_NAME = "dice_coin_prefs"
        private const val KEY_THEME_MODE = "theme_mode"
        private const val KEY_HAPTICS_ENABLED = "haptics_enabled"
    }

    private val hapticExecutor: ExecutorService = Executors.newSingleThreadExecutor { runnable ->
        Thread(runnable, "dice-coin-haptics").apply { isDaemon = true }
    }

    @Volatile private var cachedVibrator: Vibrator? = null
    @Volatile private var vibratorResolved: Boolean = false
    @Volatile private var cachedHasVibrator: Boolean? = null
    @Volatile private var cachedHasAmplitudeControl: Boolean? = null
    @Volatile private var cachedSupportedPrimitives: Set<Int>? = null
    @Volatile private var cachedHeavyClickSupported: Boolean? = null

    private val touchUsageAttributes: VibrationAttributes? by lazy {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH)
        } else {
            null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HAPTICS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            val kind = call.argument<String>("kind") ?: "dice"
            when (call.method) {
                "prepare" -> {
                    hapticExecutor.execute {
                        getVibrator()?.let { warmHapticCapabilities(it) }
                    }
                    result.success(true)
                }
                "impact" -> {
                    val rawIntensity = call.argument<Number>("intensity")?.toDouble() ?: 0.5
                    val clamped = rawIntensity.coerceIn(0.05, 1.0)
                    val vibrator = getVibrator()
                    if (vibrator == null || !hasVibratorCached(vibrator)) {
                        result.success(false)
                    } else {
                        result.success(true)
                        hapticExecutor.execute {
                            dispatchImpact(vibrator, clamped, kind)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PREFS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            when (call.method) {
                "load" -> {
                    result.success(
                        mapOf(
                            "themeMode" to (prefs.getString(KEY_THEME_MODE, "system") ?: "system"),
                            "hapticsEnabled" to prefs.getBoolean(KEY_HAPTICS_ENABLED, true),
                        ),
                    )
                }
                "save" -> {
                    val editor = prefs.edit()
                    call.argument<String>("themeMode")?.let {
                        editor.putString(KEY_THEME_MODE, it)
                    }
                    call.argument<Boolean>("hapticsEnabled")?.let {
                        editor.putBoolean(KEY_HAPTICS_ENABLED, it)
                    }
                    editor.apply()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        hapticExecutor.shutdownNow()
        super.onDestroy()
    }

    private fun warmHapticCapabilities(vibrator: Vibrator) {
        hasVibratorCached(vibrator)
        hasAmplitudeControlCached(vibrator)
        getSupportedPrimitives(vibrator)
        isHeavyClickSupported(vibrator)
    }

    private fun dispatchImpact(vibrator: Vibrator, intensity: Double, kind: String) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = buildImpactEffect(vibrator, intensity, kind) ?: return
                val attrs = touchUsageAttributes
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && attrs != null) {
                    vibrator.vibrate(effect, attrs)
                } else {
                    vibrator.vibrate(effect)
                }
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(10L + (intensity * 8.0).roundToLong())
            }
        } catch (_: SecurityException) {
            // Ignore if vibration permission is revoked at runtime.
        }
    }

    private fun buildImpactEffect(
        vibrator: Vibrator,
        intensity: Double,
        kind: String,
    ): VibrationEffect? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null

        // Use OEM heavy-click and high-scale 20ms LRA primitives so impacts
        // retain their physical snap while hitting firmly across all bounce speeds.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val heavyThreshold = if (kind == "coin") 0.70 else 0.66
            if (intensity >= heavyThreshold && isHeavyClickSupported(vibrator)) {
                return VibrationEffect.createPredefined(VibrationEffect.EFFECT_HEAVY_CLICK)
            }

            val clickThreshold = if (kind == "coin") 0.48 else 0.46
            val primitive = selectSupportedPrimitive(
                vibrator = vibrator,
                preferClick = intensity >= clickThreshold,
            )
            if (primitive != null) {
                val scale = if (primitive == VibrationEffect.Composition.PRIMITIVE_CLICK) {
                    val span = (heavyThreshold - clickThreshold).coerceAtLeast(0.1)
                    val normalized = ((intensity - clickThreshold) / span).coerceIn(0.0, 1.0)
                    (0.82 + normalized * 0.18).toFloat()
                } else {
                    val floor = 0.38
                    val span = (clickThreshold - floor).coerceAtLeast(0.06)
                    val normalized = ((intensity - floor) / span).coerceIn(0.0, 1.0)
                    (0.82 + normalized * 0.18).toFloat()
                }.coerceIn(0.05f, 1.0f)

                return VibrationEffect.startComposition()
                    .addPrimitive(primitive, scale)
                    .compose()
            }
        }

        val durationMs = 11L + (intensity * 9.0).roundToLong()
        return if (hasAmplitudeControlCached(vibrator)) {
            val amplitude = (140 + (intensity * 115.0).roundToInt()).coerceIn(1, 255)
            VibrationEffect.createOneShot(durationMs, amplitude)
        } else {
            VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
        }
    }

    private fun hasVibratorCached(vibrator: Vibrator): Boolean {
        cachedHasVibrator?.let { return it }
        val supported = vibrator.hasVibrator()
        cachedHasVibrator = supported
        return supported
    }

    private fun hasAmplitudeControlCached(vibrator: Vibrator): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        cachedHasAmplitudeControl?.let { return it }
        val supported = vibrator.hasAmplitudeControl()
        cachedHasAmplitudeControl = supported
        return supported
    }

    private fun selectSupportedPrimitive(
        vibrator: Vibrator,
        preferClick: Boolean,
    ): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        val supported = getSupportedPrimitives(vibrator)
        if (supported.isEmpty()) return null

        val candidates = if (preferClick) {
            listOf(
                VibrationEffect.Composition.PRIMITIVE_CLICK,
                VibrationEffect.Composition.PRIMITIVE_TICK,
            )
        } else {
            listOf(
                VibrationEffect.Composition.PRIMITIVE_TICK,
                VibrationEffect.Composition.PRIMITIVE_CLICK,
            )
        }
        return candidates.firstOrNull { it in supported }
    }

    private fun isHeavyClickSupported(vibrator: Vibrator): Boolean {
        cachedHeavyClickSupported?.let { return it }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false

        val supported = vibrator.areAllEffectsSupported(
            VibrationEffect.EFFECT_HEAVY_CLICK,
        ) == Vibrator.VIBRATION_EFFECT_SUPPORT_YES
        cachedHeavyClickSupported = supported
        return supported
    }

    private fun getSupportedPrimitives(vibrator: Vibrator): Set<Int> {
        cachedSupportedPrimitives?.let { return it }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return emptySet()

        val known = listOf(
            VibrationEffect.Composition.PRIMITIVE_CLICK,
            VibrationEffect.Composition.PRIMITIVE_TICK,
        )
        val supported = known.filter { vibrator.areAllPrimitivesSupported(it) }.toSet()
        cachedSupportedPrimitives = supported
        return supported
    }

    private fun getVibrator(): Vibrator? {
        if (vibratorResolved) return cachedVibrator
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        cachedVibrator = vibrator
        vibratorResolved = true
        return vibrator
    }
}
