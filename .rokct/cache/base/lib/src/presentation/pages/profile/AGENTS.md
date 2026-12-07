# Profile pages: rules (Ray)

- One pane available (phone): show the floating nav, no back button
  (2026-10-30, fleet wide).
- Profile pages declare `users` as a dependency; each page calls only
  its own backend's `cmd`s.
- Plan gating goes through `PlanAccess.gateProfileSections`, no per-SDK code.
- Sheets opened from here (edit profile, delete account) use `app_sheet.dart`.
