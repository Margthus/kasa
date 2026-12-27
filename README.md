# KASA

**Offline-First Personal Knowledge, Survival & Local AI Suite for Android**

KASA is a self-contained, privacy-first Flutter & native Android application designed to operate reliably with **zero internet connectivity**. It combines on-device GGUF large language models, offline Wikipedia/ZIM & PDF archives, vector maps with GPS, emergency survival guides, and an AES-256 encrypted personal vault inside a single industrial dark interface.

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/dashboard.png" alt="KASA Dashboard" width="24%" />
  <img src="docs/screenshots/resources.png" alt="KASA Assets & Models" width="24%" />
  <img src="docs/screenshots/assistant.png" alt="KASA Local AI" width="24%" />
  <img src="docs/screenshots/settings.png" alt="KASA Settings" width="24%" />
</p>

---

## Core Modules

1. **Local AI (`llama.cpp` • GGUF • Offline RAG)**
   - Runs quantized `.gguf` models directly on-device (Gemma 4 E2B, Gemma 3, Qwen 2.5, Llama 3.2) via `llama_flutter_android` with ARM64 NEON CPU / Vulkan support.
   - Retrieval-Augmented Generation (RAG) powered by local SQLite FTS5 across Survival guides, Map waypoints, and Knowledge archives — strictly excluding Personal Vault notes for privacy.
2. **Knowledge Base (`libkiwix` • ZIM • PDF)**
   - Embedded native Kiwix ZIM server for offline Wikipedia, WikiMed, and other OpenZIM archives.
   - Built-in PDF reader (`pdfrx`) with local file import and full-text search.
3. **Offline Maps (`MapLibre` • OSM • GPS)**
   - Offline vector map regions downloaded directly from OpenFreeMap / OpenStreetMap via MapLibre `OfflineManager`.
   - Offline GPS fix tracking and custom saved waypoints indexed in FTS5.
4. **Survival Library (`FTS5` • Checklists)**
   - Structured emergency & first-aid field guides with interactive checklists and instant offline search.
5. **Personal Vault (`AES-256-GCM` • Biometric / PIN)**
   - Encrypted private notes and `.kasaenc` file encryption backed by `flutter_secure_storage` / Android Keystore and `local_auth`.
6. **Assets / System Manager (`Kiwix OPDS v2` • `HuggingFace` • `P2P`)**
   - On-demand downloader for GGUF AI models, live Kiwix OPDS v2 ZIM & medical/survival archives across languages, and regional vector maps.
   - Multi-mirror resumable HTTP Range downloads, `.meta4` Metalink resolution, SHA-256 verification, and native libtorrent P2P support.

---

## Highlights

- **Live Telemetry HUD:** Native Android background collector reporting real-time `CPU`, `RAM`, `STORAGE`, `TEMP`, `BATTERY` (with charging indicator), `GPS` lock/satellites, `MESH` peers, and validated `ONLINE / OFFLINE` network status.
- **Proportional Storage Breakdown:** Real-time disk usage bar breaking down `LLM`, `PDF`, `ZIM`, `Maps`, `Other`, and device `Free` space.
- **Smart Partial & Turkish-Aware Search:** Prefix, mid-word substring, multi-token, and Turkish/diacritic-insensitive search across Global FTS5, Survival, Knowledge, Vault, and Assets.
- **Themes & Localization:** Dark (Rust Orange), Emergency OLED Black (battery-saving pure black), and Light themes, with live **Turkish (TR)** and **English (EN)** switching.

---

## Tech Stack

- **Framework:** Flutter (Dart), Riverpod (`flutter_riverpod`), GoRouter (`go_router`)
- **Database & Search:** Drift + SQLite3 + FTS5 (`unicode61`)
- **Native Android:** Kotlin (`DeviceTelemetryManager`, `KiwixServerManager`, `TorrentEngineManager`, `TorrentForegroundService`)
- **AI & Maps:** `llama_flutter_android`, `maplibre`, `geolocator`, `pdfrx`, `webview_flutter`
- **Security:** `cryptography` (AES-256-GCM), `flutter_secure_storage`, `local_auth`

---

## Getting Started

```bash
flutter pub get
flutter analyze
flutter test
flutter run --release
```
