/// Faz 3 (libzim) ve Faz 5 (llama.cpp) native C++ köprüleri için temel arayüz.
abstract class NativeEngineStatus {
  String get engineName;
  bool get isAvailable;
}

class NativeBridgeRegistry {
  const NativeBridgeRegistry();

  bool get isLlamaReady => false;
  bool get isLibzimReady => false;
}
