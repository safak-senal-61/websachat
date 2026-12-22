# Ktor's JVM debug detector references JDK management classes that are not
# available on Android. The code path is not used by the mobile app.
-dontwarn java.lang.management.**

# OneSignal's transitive okhttp / okhttp-sse usage references classes that are
# stripped during minification. Keep them so R8 does not fail the release build.
-dontwarn okhttp3.**
-dontwarn okio.**
-keep class okhttp3.** { *; }
-keep class okio.** { *; }
-keep class com.onesignal.** { *; }

# Agora / RealtimeKit / diğer yerel kütüphaneler (küçültme tekrar açılırsa).
-keep class io.agora.** { *; }
-dontwarn io.agora.**
-keep class com.cloudflare.realtimekit.** { *; }
-keep class live.hms.** { *; }
-dontwarn live.hms.**
