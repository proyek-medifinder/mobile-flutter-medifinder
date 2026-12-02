# Flutter Core Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class !io.flutter.embedding.android.FlutterPlayStoreSplitApplication,!io.flutter.embedding.engine.deferredcomponents.PlayStoreDeferredComponentManager**,io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# The Flutter embedding references optional Play Store deferred components.
# MediFinder does not configure deferred components or a split application.
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

# Keep annotations and reflection attributes
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Google Play Services & Sign In
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# Desugaring
-keep class java.time.** { *; }

