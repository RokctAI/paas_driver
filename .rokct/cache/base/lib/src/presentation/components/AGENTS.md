# base_sdk components: rules

## Sheets and questions (Ray, 2026-11-29)

- No plain Material list sheets and no `AlertDialog` in any app. Every sheet,
  menu and yes/no question uses `app_sheet.dart` (`showAppSheet`,
  `askAppMenu`, `askAppConfirm`, `AppSheetHead`, `AppSheetOption`,
  `AppSheetButton`). An app with its own palette passes an `AppSheetLook`.
- Sheets have curved top corners and the app's own colours; Sticks uses
  `sticks_sheet.dart`. An app is not "rebuilt" until its modals are done.
