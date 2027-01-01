# SKYPILOT AI Mobile

Independent **Android & iOS** Flutter companion and AI assistant app for the **SKYPILOT AI** ecosystem.

> This repository is **100% independent** of the desktop repository ([skypilot-ai](https://github.com/kavinsusi005-oss/skypilot-ai)). No desktop files were modified.

---

## Features

1. **Splash & Onboarding** — Futuristic dark cyan HUD splash and 3-slide introduction.
2. **AI Chat with Persistent History** — Multi-conversation SQLite storage (`sqflite`), copy/speak controls, and conversation drawer.
3. **Voice Input & Spoken Replies** — Push-to-talk speech recognition (`speech_to_text`) and interruptible TTS (`flutter_tts`).
4. **Multilingual Support** — Auto script detection and explicit selector for **English (`en-IN` / `en-US`)**, **Tamil (`ta-IN`)**, **Hindi (`hi-IN`)**, **Telugu (`te-IN`)**, **Malayalam (`ml-IN`)**, **Kannada (`kn-IN`)**, **Bengali (`bn-IN`)**, **Marathi (`mr-IN`)**, **Gujarati (`gu-IN`)**, **Punjabi (`pa-IN`)**, and **Urdu (`ur-IN`)**.
5. **BYOK AI Configuration** — Bring your own API key for **Gemini** (`gemini-3.5-flash-lite` default), **OpenRouter** (free-tier fallback pool), **OpenAI**, **Anthropic**, **Custom OpenAI-compatible** (Groq, DeepSeek, etc.), or **Ollama**. Keys are encrypted inside **Android Keystore / iOS Keychain** (`flutter_secure_storage`).
6. **Desktop Connection & Pairing** — Connects securely to `SKYPILOT AI Desktop` over HTTP/HTTPS + WebSocket (`WS`/`WSS`) with optional bearer token and disconnect control.
7. **Computer Agent Screen** — Remote task dispatch, real-time WebSocket timeline, Pause/Stop, **Emergency STOP**, and authorization confirmation sheets for sensitive commands.
8. **Browser Agent Screen** — Clearly separates **native phone browsing** (validated `http/https` URLs) from **desktop Playwright automation**.
9. **Coding Agent Screen** — Generates/explains code **natively on your phone** via your LLM provider, or dispatches coding tasks to the paired desktop workspace.
10. **Task History & Local Notifications** — Tracks local and synced desktop tasks with status pills and OS alerts (`flutter_local_notifications`).
11. **Responsive Futuristic UI** — Same dark cyan/green HUD aesthetic (`#00060A`, `#00D4FF`, `#00FF88`), animated rotating `HudOrb`, `NavigationBar` on phones and `NavigationRail` on tablets/foldables.
12. **Security-First Design** — Zero hardcoded API keys, `allowBackup="false"`, HTTPS enforced globally via `network_security_config.xml`, URL scheme validation, destructive command blocking, and confirmation gates.

---

## Project Structure

```text
skypilot-ai-mobile/
├── pubspec.yaml
├── analysis_options.yaml
├── .env.example
├── assets/branding/skypilot_mark.svg
├── android/                  # Gradle, Manifest, MainActivity, network_security_config
├── ios/Runner/               # Info.plist permissions, AppDelegate.swift
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/                 # Constants, dark cyan theme, SecureVault, PermissionGuard, utils
│   ├── models/               # ChatMessage, Conversation, DesktopPairing, TaskRecord, Alerts
│   ├── services/             # LocalDbService, LlmService, DesktopBridgeService, VoiceService, NotificationService, AppController
│   ├── widgets/              # HudOrb, StatusPill, MessageBubble, confirmation sheet
│   └── screens/              # Splash, Onboarding, HomeShell, Dashboard, Chat, Computer, Browser, Coding, Pairing, Tasks, Notifications, Settings
├── test/                     # Unit & widget tests
└── docs/
    ├── ARCHITECTURE.md
    ├── SECURITY.md
    ├── DESKTOP_INTEGRATION_PROPOSAL.md
    └── BUILD_AND_INSTALL.md
```

---

## Quick Start

1. **Install Flutter 3.22+ (stable)** — see [docs/BUILD_AND_INSTALL.md](docs/BUILD_AND_INSTALL.md).
2. **Fetch dependencies:**
   ```bash
   cd skypilot-ai-mobile
   flutter pub get
   ```
3. **Run static analysis & tests:**
   ```bash
   flutter analyze
   flutter test
   ```
4. **Run on a connected Android phone / emulator (or iOS Simulator on macOS):**
   ```bash
   flutter run
   ```
5. **Configure your API key** inside the app under **Settings → AI Provider & BYOK Vault**.

---

## Desktop Pairing Compatibility

Works out-of-the-box against the existing `SKYPILOT AI Desktop` API contract (`GET /health`, `GET /tasks`, `POST /tasks`, `GET /audit`, `POST /stop`, `WS /ws`).

For optional security hardening (pairing token enforcement, TLS/WSS, LAN bind, and fast intent routing on `/tasks`), see **[docs/DESKTOP_INTEGRATION_PROPOSAL.md](docs/DESKTOP_INTEGRATION_PROPOSAL.md)**. No changes have been made to the desktop repository.
