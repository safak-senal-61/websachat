# Ktor's JVM debug detector references JDK management classes that are not
# available on Android. The code path is not used by the mobile app.
-dontwarn java.lang.management.**
