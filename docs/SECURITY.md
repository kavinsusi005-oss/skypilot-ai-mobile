# Security & Privacy Policy

- **Zero Hardcoded Keys:** No API keys, tokens, or personal data exist anywhere in source control.
- **Platform Encrypted Storage:** API keys and optional desktop pairing tokens are stored using `flutter_secure_storage` (Android Keystore-backed `EncryptedSharedPreferences`, iOS Keychain with `first_unlock`).
- **Backup Disabled:** Android manifest sets `android:allowBackup="false"` to prevent unencrypted cloud backups of local app state.
- **Network Transport:** Android `network_security_config.xml` enforces HTTPS globally and only permits cleartext traffic for explicit localhost/emulator testing hosts. Enable **Use Encrypted TLS** in Desktop Pairing for any LAN/remote bridge.
- **Sensitive Action Authorization:** `PermissionGuard` blocks destructive commands (`format`, `diskpart`, `bcdedit`, MFA/password bypass) and requires explicit user confirmation in `confirmation_sheet.dart` before deleting files, installing software, sending messages, purchases, shutdowns, or publishing actions.
- **Safe URL Validation:** External links allow only `http` and `https` schemes (rejects `javascript:`, `file:`, etc.).
- **Emergency STOP:** Always accessible from the Dashboard and Computer Agent screens to halt mobile voice and send immediate stop signals to the paired desktop.
