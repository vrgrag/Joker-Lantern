# Release builds shrink and obfuscate; these are the pieces that are reached
# reflectively and would otherwise be stripped.

# Flutter's embedding and deferred-component hooks.
-keep class io.flutter.** { *; }
-dontwarn io.flutter.embedding.**

# Scheduled notifications are rebuilt from serialized data at boot.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keep class * extends com.dexterous.flutterlocalnotifications.models.** { *; }

# Desugared java.time classes referenced by the notification scheduler.
-dontwarn java.time.**
