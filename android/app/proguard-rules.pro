# R8 rules for the release build. Flutter and the plugins ship their own
# consumer rules; these cover what they can miss.

# Flutter deferred components reference Play Core classes the app doesn't ship.
-dontwarn com.google.android.play.core.**

# flutter_local_notifications stores notification details with Gson.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class * extends com.google.gson.TypeAdapter
-keep class * implements com.google.gson.TypeAdapterFactory

# Firebase Messaging background handler.
-keep class io.flutter.plugins.firebase.messaging.** { *; }
