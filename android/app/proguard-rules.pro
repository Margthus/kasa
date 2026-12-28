# Keep all native JNI / SWIG classes, directors, and callbacks for libtorrent4j
-keep class org.libtorrent4j.** { *; }
-dontwarn org.libtorrent4j.**

# Keep all native JNI classes and methods for Kiwix (libkiwix & libzim)
-keep class org.kiwix.** { *; }
-dontwarn org.kiwix.**

# Keep llama_flutter_android plugin, Pigeon APIs, and Kotlin Function callbacks invoked from C++ llama_jni
-keep class com.write4me.llama_flutter_android.** { *; }
-dontwarn com.write4me.llama_flutter_android.**
-keep interface kotlin.jvm.functions.** { *; }
-keep class * implements kotlin.jvm.functions.Function0 { *; }
-keep class * implements kotlin.jvm.functions.Function1 { *; }
-keep class * implements kotlin.jvm.functions.Function2 { *; }

# Keep MapLibre & PDFium/pdfrx JNI bindings
-keep class org.maplibre.** { *; }
-dontwarn org.maplibre.**
-keep class jp.espresso3389.pdfrx.** { *; }
-dontwarn jp.espresso3389.pdfrx.**

# Keep KASA Android native bridge & foreground service classes
-keep class com.example.kasa.** { *; }

# Keep all classes with native methods (general JNI safety)
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
