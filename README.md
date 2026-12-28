# KASA

**Offline-First Personal Knowledge, Survival & Local AI Suite for Android**

KASA is a self-contained, privacy-first Flutter & native Android application designed to operate reliably with **zero internet connectivity**. It combines on-device GGUF large language models with offline ZIM/PDF RAG, offline Wikipedia/ZIM & PDF archives, vector maps with GPS, emergency field tools (flashlight, hardware compass, 16-language spoken phrasebook, rescue whistle), survival guides, and an AES-256 encrypted personal vault inside a single industrial dark interface.

---

## Screenshots

<p align="center">
  <img src="docs/screenshots/dashboard.png" alt="KASA Dashboard & Emergency Tools" width="31%" />
  <img src="docs/screenshots/phrasebook.png" alt="KASA 16-Language Emergency Phrasebook" width="31%" />
  <img src="docs/screenshots/maps.png" alt="KASA Offline Vector Maps" width="31%" />
</p>
<p align="center">
  <img src="docs/screenshots/assistant.png" alt="KASA Local AI & Offline RAG" width="31%" />
  <img src="docs/screenshots/resources.png" alt="KASA Assets & Models" width="31%" />
  <img src="docs/screenshots/settings.png" alt="KASA Settings & 18 Languages" width="31%" />
</p>

---

## Emergency Quick Tools (Home Dashboard)

Built directly onto the home screen using native Android hardware APIs (100% offline, zero external dependencies):

- **Flashlight (Torch):** One-tap rear LED flashlight toggle via Android `CameraManager`.
- **Tactical Compass:** Live hardware sensor compass (`TYPE_ROTATION_VECTOR` with accelerometer + magnetometer fallback), rotating degree bezel, cardinal headings, center tilt level, and calibration indicator.
- **Emergency Phrasebook (16 Spoken Languages):** 24 life-saving emergency, medical, and shelter phrases across **16 target languages** (English, Spanish, French, German, Italian, Portuguese, Dutch, Polish, Ukrainian, Russian, Hebrew, Persian, Hindi, Chinese, Japanese, Korean). Displays the target emergency language on top and the selected app language below, with one-tap Android `TextToSpeech` playback.
- **Rescue Whistle:** High-penetration real acoustic rescue whistle (`USAGE_ALARM`, looped playback) for emergency signaling.

---

## Core Modules

1. **Local AI (`llama.cpp` • GGUF • Hybrid Offline RAG)**
   - Runs quantized `.gguf` models directly on-device (Gemma 4 E2B, Gemma 3, Qwen 2.5, Llama 3.2) via `llama_flutter_android` tuned for ARM64 NEON 4-core performance / Vulkan.
   - **Hybrid Offline RAG:** Searches directly inside installed `.zim` archives (HTML articles & embedded Nautilus PDFs via native C++ `libzim`), standalone `.pdf` documents (`pdfrx` text extraction), and SQLite FTS5 across Survival guides and Map waypoints — with Turkish ↔ English stem matching and strict exclusion of Personal Vault notes.
2. **Knowledge Base (`libkiwix` • ZIM • PDF)**
   - Embedded native Kiwix ZIM server for offline Wikipedia, WikiMed, and OpenZIM archives (including embedded PDFs opened directly in the native PDF viewer).
   - Built-in PDF reader (`pdfrx`) with local file import and full-text search.
3. **Offline Maps (`MapLibre` • OSM • GPS)**
   - Clean, unobstructed vector maps with top-right **Dark / Light (White)** map theme switching for both OpenFreeMap online layers and offline `.pmtiles` / `.mbtiles` packs.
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
- **18 App Languages (LTR + RTL):** Full interface localization in **Türkçe, English, Español, Français, Deutsch, Italiano, Português, Nederlands, Polski, Українська, Русский, العربية (RTL), עברית (RTL), فارسی (RTL), हिन्दी, 中文, 日本語, 한국어** — switchable live from Settings.
- **Themes:** Dark (Rust Orange), Emergency OLED Black (battery-saving pure black), and Light themes.

---

## Tech Stack

- **Framework:** Flutter (Dart), Riverpod (`flutter_riverpod`), GoRouter (`go_router`)
- **Database & Search:** Drift + SQLite3 + FTS5 (`unicode61`)
- **Native Android:** Kotlin (`EmergencyToolsManager`, `DeviceTelemetryManager`, `KiwixServerManager`, `TorrentEngineManager`, `TorrentForegroundService`)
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
