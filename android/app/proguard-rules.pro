# Keep socket.io-client and its underlying networking dependencies
# so R8/ProGuard does not strip them in release builds.

-keep class io.socket.** { *; }
-keep class okhttp3.** { *; }
-keep class okio.** { *; }
-dontwarn okhttp3.**
-dontwarn okio.**
