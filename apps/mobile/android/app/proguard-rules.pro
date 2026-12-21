# Ktor's JVM debug detector references JDK management classes that are not
# available on Android. The code path is not used by the mobile app.
-dontwarn java.lang.management.**

# OkHttp SSE 4.x retains a reference that is absent when another dependency
# resolves OkHttp 5. The app does not use this SSE code path.
-dontwarn okhttp3.internal.Util
