## 1.4.0

* feat(tray): `DesktopTray.instance.start` takes `onHide` and `onQuit`, for work that must stop when the person closes the window or quits (agent queue item 410: a Stick using the person's computer). Close still hides the window and Quit still ends the app, which waits two seconds for `onQuit` at most. An app that passes neither sees no change.

## 1.3.0

* feat(tray): a Windows tray icon any app can turn on (queue item 164, Ray 2026-12-20: shared features go in their SDK). `DesktopTray.instance.start(icon:, tooltip:, openLabel:, quitLabel:)` puts the app's own icon in the tray; closing the window then hides the app instead of quitting, and the tray menu has Open and Quit. Off until an app calls it, Windows only, and a tray that can't start leaves the window closing normally. Moved from the Sticks app (agent_sdk SticksTray), which now turns it on with its own icon and words. New dependencies window_manager ^0.4.3 and tray_manager ^0.3.2, the ranges agent_sdk used. Built by Claude Duet.

## 1.2.3

* fix(windows): the desktop CMake template disables C4238 (/wd4238) alongside /WX. Plugins such as firebase_auth raise C4238 (class rvalue used as lvalue), which /WX turned into C2220 and failed the Windows build. /WX otherwise stays on.

## 1.2.2

* Flag, not fix: the `app_type.pos` block (macOS/Linux runners) now carries a
  `_comment_pos_profile_retired` note. The `pos` composer profile is being
  retired in favour of `manager`, which leaves this the only `app_type.pos`
  block in any SDK manifest, but the owner has not ruled on re-keying it and
  the two templates are still hardcoded to `admin_desktop`, so the block is
  kept as-is and inert rather than renamed or deleted (2026-09-02 fix wave,
  item H2).
* Align `pubspec.yaml` with the manifest version (it had been left at 1.1.0
  while the manifest advanced to 1.2.1).

## 1.2.1 and earlier

* Predate this changelog; see the git history of `desktop/dart/manifest.json`.
