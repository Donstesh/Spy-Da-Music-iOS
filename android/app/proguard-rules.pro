# Play Core rules
-keep class com.google.android.play.core.** { *; }
-keep class com.google.android.play.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.play.**

# Stripe rules
-keep class com.stripe.android.** { *; }
-keep class com.reactnativestripesdk.** { *; }
-keep class com.stripe.android.pushProvisioning.** { *; }
-dontwarn com.stripe.android.**

# Flutter rules
-keep class io.flutter.** { *; }
-keep class io.flutter.plugin.** { *; }