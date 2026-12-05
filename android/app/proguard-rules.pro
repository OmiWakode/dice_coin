## Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }
-dontwarn com.google.android.play.core.**

## Keep RoomDatabase *_Impl no-arg constructors under R8 full mode (used by WorkManager / GMA SDK)
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}