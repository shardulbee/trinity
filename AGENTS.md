# Trinity

Tap your iPhone on an NFC card to lock a set of apps. Only that same card unlocks them.

- **Cards** are any NFC tags (NTAG213/215 etc.), known by their UID; nothing is written to them.
  Each card starts one **mode** (Sleep, Work, Family…), and only that card ends it, so a card
  left downstairs means going downstairs to unlock.
- **Modes** pick apps, categories and sites with Apple's Screen Time picker; locking applies them
  with ManagedSettings, which survives app kills and reboots.
- **Emergency unlock**: 5 per calendar month.

State is one JSON blob in UserDefaults (`Store.swift`). No server, no account.

## Build

- Simulator: `mac run scripts/sim-build` (NFC is faked there; `-fakeUID XX:..` picks the UID).
- Phone: `mac phone install` runs `scripts/ios-ship`, which exports a **development**-signed
  build: the Family Controls entitlement is development-only until Apple grants distribution.
