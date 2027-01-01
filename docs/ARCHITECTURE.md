# SKYPILOT AI Mobile — Architecture

## Ecosystem Separation

| Capability | Mobile Native (Runs on Phone) | Paired Desktop (Runs on Windows PC) |
|---|---|---|
| AI Chat & Q&A | Yes (`LlmService` + BYOK keys) | Optional |
| Multilingual Voice (STT/TTS) | Yes (`speech_to_text` + `flutter_tts`) | Desktop has `edge-tts` |
| Code Generation & Explanation | Yes (`LlmService`) | Desktop creates/runs project files |
| Web Links & Search | Yes (`url_launcher`, `http/https` only) | Desktop runs full Playwright DOM agent |
| Mouse, Keyboard, Screenshots | No (OS restricted) | Yes via `DesktopBridgeService` |
| Launching Windows Apps (WhatsApp, Notepad, etc.) | No | Yes via `DesktopBridgeService` |

## Data Flow

```text
Screens (UI)
   │
   ▼
AppController (ChangeNotifier)
   ├── LocalDbService (SQLite: conversations, messages, tasks, notifications)
   ├── SecureVault (Android Keystore / iOS Keychain)
   ├── LlmService (Gemini, OpenRouter Pool, OpenAI, Anthropic, Custom, Ollama)
   ├── VoiceService (STT + Multilingual TTS)
   ├── NotificationService (Local OS Alerts)
   └── DesktopBridgeService (HTTP/HTTPS + WS/WSS ──► SKYPILOT AI Desktop FastAPI)
```

## Existing Desktop API Contract Used (Read-Only Reference)

- `GET /health` — verifies server status, active provider/model, computer control flag, and emergency stop state.
- `GET /tasks?limit=50` — syncs desktop task history to mobile.
- `POST /tasks` — submits `{ "goal": "...", "agent_mode": "computer|browser|coding" }`.
- `GET /audit?limit=100` — reads security audit trail.
- `POST /stop` — triggers Emergency STOP on desktop.
- `WS /ws` — streams real-time planner events and sends `{ "command": "pause" | "resume" | "stop" }`.
