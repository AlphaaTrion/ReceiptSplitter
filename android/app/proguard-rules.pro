# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Google ML Kit
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Google Play Core (referenced by Flutter engine but not used)
-dontwarn com.google.android.play.core.**

# Keep annotations
-keepattributes *Annotation*
