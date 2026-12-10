# Flutter release defaults are provided by proguard-android-optimize.txt.
# Keep rules for plugins that use reflection / platform channels.
-keep class io.flutter.** { *; }
-keep class com.frecuenza.workout.** { *; }
# speech_to_text / TTS use platform channels only; no extra keep rules needed.
-dontwarn com.google.**
