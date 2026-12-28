# Keep all native JNI / SWIG classes, directors, and callbacks for libtorrent4j
-keep class org.libtorrent4j.** { *; }
-dontwarn org.libtorrent4j.**

# Keep all native JNI classes and methods for Kiwix (libkiwix & libzim)
-keep class org.kiwix.** { *; }
-dontwarn org.kiwix.**

# Keep KASA Android native bridge & foreground service classes
-keep class com.example.kasa.** { *; }

# Keep all classes with native methods (general JNI safety)
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
