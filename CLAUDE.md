# LG webOS Remote

iOS SwiftUI app to control LG webOS TVs via SSAP WebSocket protocol. No external dependencies.

## Key Files
- `LGTVService.swift` — core service: WebSocket, SSAP handshake, commands, WoL, TV discovery
- `RemoteView.swift` — main UI with floating glass FABs (D-pad bottom-left, Settings bottom-right)
- `DPadView.swift` — D-pad navigation half-sheet modal
- `SettingsView.swift` — TV discovery (subnet scan) + manual IP/MAC config
- `InputPickerView.swift` — input switcher with synthetic "TV" live input
- `HapticManager.swift` — haptic feedback helpers
- `KeychainStore.swift` — Keychain wrapper for the TV pairing key

## Protocol
- Connection fallback: `wss://<ip>:3001` → `wss://<ip>:3636` → `ws://<ip>:3000`
- SSAP registration handshake required on connect; client-key stored in the Keychain
- D-pad uses a separate pointer input socket: sends `type:button\nname:BUTTONNAME\n\n`
- Volume uses `type: subscribe` for real-time updates
- Wake-on-LAN via UDP magic packet broadcast to MAC address

## Key Decisions
- TV discovery scans port 3000 (plain TCP) on /24 subnet — Bonjour didn't work across WiFi/Ethernet
- Hidden inputs: `["av", "sonos"]`
- Disconnect on background, reconnect on foreground to prevent socket abort errors
- `ITSAppUsesNonExemptEncryption = false` in Info.plist
- Pairing key lives in the **Keychain, not UserDefaults** — UserDefaults is wiped on
  reinstall, which made the TV re-show its "accept this connection" prompt. Keychain
  survives reinstalls. `clientKey` keeps a one-time UserDefaults→Keychain migration for
  users on older builds; don't "simplify" this back to UserDefaults.
- GitHub Pages paths are case-sensitive: the live site is `/LGRemote/`, **not** `/lgremote/`.
  The lowercase form 404s, and a dead Privacy Policy URL is an automatic App Store rejection.

## Preferences
- No "Co-Authored-By: Claude" in commit messages

## Build & Deploy

"Commit" means commit + archive + upload to TestFlight. Always run the full pipeline.

### Commands
  ```bash
  # 1. Commit (only when asked)
  git add <files> && git commit -m "message"

  # 1b. Bump the build number — REQUIRED, App Store Connect rejects a reused one.
  #     MARKETING_VERSION stays 1.0; CURRENT_PROJECT_VERSION must increase every upload.
  #     Last uploaded: 1.0 (2). Verify the archive with:
  #       plutil -extract ApplicationProperties.CFBundleVersion raw ./build/LGRemote.xcarchive/Info.plist

  # 2. Archive
  xcodebuild archive -scheme LGRemote \
    -archivePath ./build/LGRemote.xcarchive \
    -destination 'generic/platform=iOS'

  # 3. Export + Upload (ExportOptions.plist has destination=upload)
  xcodebuild -exportArchive \
    -archivePath ./build/LGRemote.xcarchive \
    -exportPath ./build \
    -exportOptionsPlist ExportOptions.plist

  Prerequisites

  - Apple ID credentials stored in keychain: xcrun notarytool store-credentials "AC_PASSWORD"
  - Automatic signing configured in Xcode with a valid team
  - ExportOptions.plist at project root with your team ID
