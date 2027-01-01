# Desktop Integration Proposal (No Desktop Changes Applied)

> **Status:** PROPOSAL ONLY — Per your requirement, **ZERO modifications were made** to `d:\Mini Proj\skypilot-ai` or its GitHub repository.

The mobile app already speaks the exact existing desktop FastAPI + WebSocket contract (`GET /health`, `GET /tasks`, `POST /tasks`, `GET /audit`, `POST /stop`, `WS /ws`).

For **production LAN/remote pairing security**, the following optional desktop-side upgrades are recommended whenever you explicitly approve modifying the desktop repository:

## 1. Pairing Token Authentication
- Generate a random 256-bit pairing token when the user enables mobile pairing on desktop.
- Display a **QR code** containing `{ "host", "port", "tls", "token" }`.
- Require `Authorization: Bearer <token>` on all HTTP endpoints (`/tasks`, `/audit`, `/stop`) and `?token=<token>` (or header) on `WS /ws`.
- The mobile app **already supports** storing this token in Keystore/Keychain and sending it on every request and WebSocket connection.

## 2. Encrypted Transport (TLS / WSS)
- Serve the desktop API behind a self-signed or Tailscale/WireGuard HTTPS certificate (`wss://` for WebSockets).
- Never expose port `8765` directly to the public internet without a VPN or TLS reverse proxy.

## 3. LAN Binding & Device Revocation
- Currently `SKYPILOT_API_HOST` defaults to `127.0.0.1`. Add a **Mobile Pairing** toggle in Desktop Settings to bind `0.0.0.0` (LAN only) with a one-click **Revoke All Paired Phones** button.

## 4. Fast Intent Routing Endpoint
- Currently `POST /tasks` calls `runtime.planner.run_task(...)` directly.
- Switching it (or adding `POST /message`) to `runtime.planner.handle_message(...)` enables instant replies and single-step actions (e.g. `"open whatsapp"`, `"weather"`, `"system stats"`) from mobile just like Desktop v3.0.

## 5. Screenshot Streaming
- Emit base64/URL preview thumbnails (or `GET /screenshots/latest`) with auth so the mobile Computer Agent screen can display the live Set-of-Marks desktop preview.

Reply with explicit approval if you want any of these applied to `skypilot-ai` desktop in the future.
