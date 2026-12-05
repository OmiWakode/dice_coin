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
import kotlin.math.roundToInt
import kotlin.math.roundToLong

class MainActivity : FlutterActivity() {
    companion object {
        private const val HAPTICS_CHANNEL = "cheeseball.dice_coin/haptics"
    }

    private var cachedSupportedPrimitives: Set<Int>? = null
    private var cachedHeavyClickSupported: Boolean? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HAPTICS_CHANNEL,
        ).setMethodCallHandler { call, result ->
            val kind = call.argument<String>("kind") ?: "dice"
            when (call.method) {
                "prepare" -> {
                    getVibrator()?.let { warmHapticCapabilities(it) }
                    result.success(true)
                }
                "impact" -> {
                    val rawIntensity = call.argument<Number>("intensity")?.toDouble() ?: 0.5
                    result.success(triggerImpact(rawIntensity.coerceIn(0.05, 1.0), kind))
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun warmHapticCapabilities(vibrator: Vibrator) {
        getSupportedPrimitives(vibrator)
        isHeavyClickSupported(vibrator)
    }

    private fun triggerImpact(intensity: Double, kind: String): Boolean {
        val vibrator = getVibrator() ?: return false
        if (!vibrator.hasVibrator()) return false

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = buildImpactEffect(vibrator, intensity, kind) ?: return false
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    val attrs = VibrationAttributes.createForUsage(
                        VibrationAttributes.USAGE_TOUCH,
                    )
                    vibrator.vibrate(effect, attrs)
                } else {
                    vibrator.vibrate(effect)
                }
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(10L + (intensity * 8.0).roundToLong())
            }
            true
        } catch (_: SecurityException) {
            false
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
        return if (vibrator.hasAmplitudeControl()) {
            val amplitude = (140 + (intensity * 115.0).roundToInt()).coerceIn(1, 255)
            VibrationEffect.createOneShot(durationMs, amplitude)
        } else {
            VibrationEffect.createOneShot(durationMs, VibrationEffect.DEFAULT_AMPLITUDE)
        }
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
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }
}
