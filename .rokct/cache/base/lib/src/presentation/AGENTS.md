# base_sdk screens: Ray's UI rules (apply to every app)

Ray owns UI. These are his standing rules; the folders below carry the
rules for their own area. Source: agent `.rokct/decision_log.md`.

- Every screen works in light and dark (check logos and colours).
- All user text goes through TrKeys + getTranslation (English, Afrikaans).
- Reuse finished screens' layout and shared components; no default
  Material look, gradient blobs, emoji icons or oversized brand names.
- Icons come from `remixicon` (class `Remix`), never `flutter_remix`.
- Bottom bars: use the shared floating bar (`adaptive_bar.md` in agent).
- Login screens: light and dark versions, always a Skip, live data. A
  sign-in button shows only where it works (Google on Android, Apple on
  iOS); Apple and Facebook stay off until tested. Each app declares its
  login through `auth_sdk`; do not patch the old shared login sheet.
- Render from real code with demo data before a PR; unsettled design
  goes to Ray with pictures.
