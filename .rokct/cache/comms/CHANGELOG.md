## 1.35.0

- feat(android): `NotifyLook.conversation` takes a `face`, the drawing of whoever writes, for the large picture of the notice (Ray 2026-12-28, for the Sticks). Without one, or when the phone refuses it, the app's own icon stands there as before, so no other app changes. Apps with a copy of `NotifyLook.kt` take it along. Built by Claude Duet.

## 1.33.1

- fix(android): several senders at once keep the shared notification look. Notices that shared a group lost their small icon and the app's name to a heading that Android draws above them; now each conversation stands by itself (`NotifyLook.alone`), also when an app gives a `group`. On Android 10 and older, where the look doesn't exist, the heading stays. Apps with a copy of `NotifyLook.kt` take it over. Built by Claude Duet.

## 1.33.0

- fix: the page of other businesses says in plain words what Open does between two businesses of one owner: it shares nothing by itself, only a brief you send goes over, and it can be closed again (Ray 2026-12-28: "What does open do", "So I tap open once and they share until I close?"). A business that isn't open says so, and End this reads Close this again there.
- fix: a refusal in these rooms and on Automations shows the server's reason or a plain line, never the text of an exception (base_sdk 1.146.0). Built by Claude Duet.

## 1.32.0

- fix: blind mode speaks on a phone without a screen reader too (agent queue item 234). Its words were only announcements, which nobody hears when no screen reader is on. An app gives the phone's own voice with `BlindModeScreen.voice`; with a screen reader on only that one speaks, as before. One line comes after the other, and a press stops what is being said.
- fix: opened without a connection, blind mode stopped without a word and no press started it again. It says that something is wrong, looks again every ten seconds and at each press, and then greets the person.
- fix: when the phone can't listen, blind mode says so also where the phone answers with an error.
- fix: the phone's own question for the microphone makes no sound, so blind mode says that it is on the screen (`BlindEarsAsk`). Built by Claude Duet.

## 1.31.0

- feat: files go along with a brief and with the work, between two businesses of one owner (agent queue item 1004, second part): pictures, PDF, Word, Excel, PowerPoint and plain text, five at most, 7 MB each. An app says how a file is picked and shown (`RoomsDress.pickFile`, `openFile`); without them the names show and nothing can be added. The button shows only when the server's room says `takes_files`. Built by Claude Duet.

## 1.30.0

- feat: rooms with other businesses (agent queue item 299, Ray 2026-12-23: "Yes and renders fine"). An owner invites another owner by email address, who says yes or no in their own app; each picks what the other may ask about (prices, delivery times, stock) and which Stick writes the answers. A question is a few short fields, and every answer goes only after its owner's yes to the exact words. Either ends it at any time. `BusinessRoomsView`, `BusinessRoomView` and `RoomAnswer` over core's `api.rooms.*`, dressed by the app with `RoomsDress`. Built by Claude Duet.
- feat: a person with two businesses opens a room between them with one press, for jobs (agent queue item 1004, Ray 2026-12-25: "We plan to have cortex as agency for digital marketing for our businesses"). A brief goes over, written by the owner or by their chief of staff and sent by the owner; the work comes back, and the owner says yes or asks for a change. Files can't go along yet. Built by Claude Duet.
- feat: owners with a room can ask each other for a time to meet (Ray 2026-12-25: "let your stick talk to my stick and arrange date"). The other one ticks up to three free times from their calendar, the first one picks, and it is in both calendars. Nothing else of a calendar is seen. Built by Claude Duet.

## 1.29.0

- feat: a timed notice can carry a button and says what the person opened. `LocalNotifications.scheduleNotification` takes `payload` and one `action` (`NoticeAction`), `LocalNotifications.opened` and `openedAtStart` tell the app which was tapped, also when the notice started the app. First used by Sticks: a tender briefing's reminder offers to record it (Ray 2026-12-25: "when reminding you it give you option to record"). An app that passes neither sees no change.

## 1.28.0

- feat: the page where an owner switches on the emails their business sends customers by itself, such as booking confirmations and invoice reminders (agent queue item 468, Ray 2026-12-22: "Build"). All are off until switched on. The first time, the owner reads the exact words with an example filled in and approves them once; changed words or days are approved again. It also shows what went out and why one didn't, lets the owner stop them for one person, and pick where answers go. `AutomationsView`, `AutomationsRepository` over `api.automations.*` (Pulsar `ready_automations`); an app opens it in its own page. Built by Claude Duet.

## 1.27.0

- fix(android): a reminder set for a time shows at that time. `LocalNotifications.scheduleNotification` gave the time to Android, but no app declared the two receivers Android hands it back through, so no reminder of any app ever showed on an Android phone. They are in this SDK's manifest now, and a restart of the phone sets waiting reminders again. Where Android 14 and newer don't let the app wake the phone to the minute, the reminder comes within a few minutes instead of failing. Found while building the day plan (agent queue item 483). Built by Claude Duet.

## 1.26.4

- The old add a card page nothing opened is gone (queue item 376).

## 1.26.3

- Page and section loading shows shimmers in the shape of what is coming, never a spinner (queue item 375).

## 1.26.2

- fix: in demo mode the help, terms and privacy pages show their text again. On 26 Sept the app moved to the public question list and to asking for a page by its route, but the demo answers kept the old shape, so help said it couldn't reach the server and the other two came up empty. Real accounts were never affected. The push permission test compiles again too. Fixed by Claude Duet.

## 1.26.1

- fix: the manager's notification page has its imports in order again. Since 7 Dec one import sat inside another, so the Manager app stopped at `Expected to find ';'`. No screen change. Fixed by Claude Duet.

## 1.26.0

- feat: one press, beside blind mode, for any app with someone to talk to (Ray 2026-12-22: "Bible I think will use it"). Holding the phone's assistant button opens the app from any other app. Moved from the Sticks app: the spoken setup step before blind mode (`BlindOnePressScreen`), the settings page (`OnePressPage`), the phone calls (`OnePress`, `OnePressBridge.kt`) and the words in English and Afrikaans, which now take the app's name. Off until an app sets `onePressSwitchedOn`; no other app gets a permission, an assistant entry or a screen. Needs base_sdk 1.134.2 to register the bridge. Built by Claude Duet.

## 1.25.1

- fix: the policy text PolicyReader loads is now `PolicyText`. Its old name, `PolicyPage`, is also corporate_sdk's screen, so every app with both SDKs stopped building (Polaris and Minilauncher, 21 Dec: "'PolicyPage' is imported from both"). No screen change. Fixed by Claude Duet.

## 1.25.0

- feat: one notification look for every app (Ray 2026-12-20: "Can that look be the standard all app use?"). On Android 11 and later, alerts, pushes shown while the app is open and reminders show the app's own logo large with its small icon at the corner, headed "<title> · <app> · now", like the Sticks' own notifications and the update notice. Each app shows its own logo and name. Older phones keep the plain notice. New `NotifyLook` and its native half `NotifyLook.kt` (installed; needs base_sdk 1.134.1, which registers it). Fixed by Claude Duet.

## 1.24.1

- The driver and manager notification lists and Add card call `showAppSheet` (base_sdk 1.125.0 deletes `AppHelpers.showAlertDialog`).

- chore: the Languages sheet test opens it through `showAppSheet`; the old helper's wide-window END-anchor test is gone with the helper (base_sdk 1.125.0).

## 1.24.0

- feat: the manager notification's order sheet open through base_sdk's shared app sheet (showAppSheet, app_sheet.dart) instead of showCustomModalBottomSheet / showModalBottomSheet / showDialog (Ray, 29 Nov: no old-style modals).

## 1.23.7

- Notifications inbox: app-styled header instead of the default blue bar, placeholder rows instead of spinners, retry line translated.

## 1.23.6

- chore: licence file carries the owner line.

# Changelog

## 1.23.5

- feat(i18n): Afrikaans copy for 2 translation keys this SDK uses and English copy for 2, so both languages are complete. No behaviour change in English except proper wording where a key was humanized.

## 1.23.4

* feat(notifications): `LocalNotifications.show` takes optional `group` and `groupTitle`. With a group, Android stacks every alert with that key under one heading (a silent group summary), so a sender keeps all its notifications together; iOS uses the group as thread id. Callers that do not pass a group are unchanged. Covered by `test/local_notifications_alert_test.dart`.

## 1.23.3

* fix(notifications): Ray, 2026-11-06, on Sticks: "it's not animating push and it's not using notification icon in res/". `LocalNotifications` now starts with `@drawable/notification_icon`, the white silhouette every app shell ships (base_sdk's Android template, also FCM's default icon), and falls back to `@mipmap/ic_launcher` only when an app has no such file (`invalid_icon`). `show()` posts on a new `alerts` channel (importance max, priority max, message category, sound and vibration), so the alert slides down over the screen. The old `general_notifications` channel is left alone: Android keeps a channel's importance from when it was first made, so reusing it could stay quiet. Every app on comms_sdk gets both. Covered by `test/local_notifications_alert_test.dart`.

## 1.23.2

* feat(tour): the manager tour shell (paas_manager) tours `/list-notification`; the step lives there, not in the shared comms fragment, because the route exists only in the manager and driver composes. Demo sessions get a stocked notification list (`api.notification.get_user_notifications`, five fictional rows, two unread) and an unread count that matches it; `get_notification_count.json` also moves to the `{data: {count}}` shape `NotificationRepositoryImpl.getCount` reads (it held the old `{notification, transaction}` shape, so the count always read 0). Covered by `test/demo_fixtures_real_repository_test.dart`. No version bump (tour and fixtures only).

* chore(guide): version for the notification inbox coach-mark (GuideHost on NotificationInboxPage, anchor on Read all; #324 landed without a bump).

## 1.23.1

* fix(notifications): NotificationInboxPage and NotificationBell import base_sdk's ApiResult, so their `.when` calls resolve. The extension lives in api_result.freezed.dart and failed to compile in hosts that did not already import it.

## 1.23.0

* feat(notifications): an inbox and a bell. `NotificationInboxPage` lists the signed-in user's notifications (api.notification.get_user_notifications), marks one read on tap (read_one_notification) and all read from the header (read_all_notifications), using the existing NotificationRow and NotificationReadAllAction. `NotificationBell` shows the unread count (get_notification_count) as a badge and awaits the host's onOpen, then refreshes. Both are exported from comms_sdk. The host declares the route and pushes it by path. Defaults: newest first as the server returns; the badge shows up to 99 then 99+; a failed count leaves the last value; both no-op when NotificationRepositoryFacade is not registered.
* feat(notifications): the inbox pages in further notifications as the list is scrolled, until a page comes back short. A failed page load shows a "Tap to retry" row instead of retrying on its own.

## 1.22.4

* fix(language): the Languages sheet waits for Save to finish before it
  closes, so a translations error still shows (as 1.22.2 meant), and the
  chosen language now applies at once (base_sdk 1.88.3).
* fix(windows): the notification sound rings 3 times for each new
  notification, then stops. It used to loop until the unread count went
  down, and supacharge has no notification list, so it never stopped.
  Polling still runs every 10 seconds.
* fix(push): a message that arrives while the app is open, and that no
  feature claims, now shows as a notification. Before, it showed nothing.
  The toast and banner text is translated.
* Requires base_sdk >= 1.88.3.

## 1.22.3

* fix(wiring): the customer app's chat ("Chat with a shop" on a shop page,
  "Chat with us" on home layout 4) and notification settings (Profile >
  My account > Notifications) threw a StateError, because no SDK declared
  `AppRoutes.pushChatRoute` or `pushSettingRoute` for the customer app.
  comms_sdk now installs route shells for its chat and settings pages
  (`/chat`, `/setting`) in the customer app and declares both methods.
* fix(wiring): `EmbeddedWidgets.chatPage` is declared for every app, so the
  loan screen's chat no longer throws a StateError either.

## 1.22.2

* fix(comms): the Languages sheet's Save passes `userInitiated: true` to
  `makeSelectedLang` (base_sdk 1.83.5), so a translations failure after the
  person saves still shows, while the same call made on load stays silent.

## 1.22.1

* fix(comms): the Languages sheet and the notification list (and its order
  pane routes) read their surface and ink from Theme.of(context) at build
  time instead of AppStyle.isDark and its mode statics, so a live dark/light
  switch restyles them.

## 1.22.0

* fix(comms): notification badge count reads `data.count`; the notification
  list sends `start`/`limit` and reads the wrapped rows.
* fix(comms): Help/FAQ calls the public `api.faq.get_faqs`; Terms and Privacy
  send `route` to `api.page.get_page` and read its `translation`.

## 1.21.0

* feat(comms): `PushMessageDispatcher` feeds received FCM messages into
  base_sdk 1.79.0's `PushMessages` by `data['type']`. A new boot hook,
  `comms-push-message-dispatch`, starts it on Android, iOS and macOS.
* Foreground messages and taps that open the app are dispatched at once.
  A message that arrives while the app is suspended or closed reaches
  `firebaseMessagingBackgroundHandler` in a background isolate, where no
  feature SDK has a handler. Its data is queued (newest 20) and replayed
  at start and on every resume.
* Adds `shared_preferences` as a direct dependency (base_sdk's pin).
* Requires base_sdk >= 1.79.0.
* Tests: `test/push_message_dispatcher_test.dart`.

## 1.20.0

* feat(comms): `DeviceLiveActivitySink` passes base_sdk 1.78.0's
  `LiveActivitySnapshot.showProgress` to the device. The Android
  `LiveUpdatesChannel` draws no progress bar when it is false.

## 1.19.0

* feat(comms): `DeviceLiveActivitySink`, the platform half of base_sdk
  1.76.0's `LiveActivities`. A new boot hook, `comms-live-activity-sink`,
  registers it.
  - Android 16: the sink asks the host's `rokct/live_updates` channel for a
    promoted `ProgressStyle`. The Kotlin for that channel is a scaffold in
    `templates/native/android`.
  - Otherwise, and on Android 15 and older, the sink posts an ongoing entry
    on the new "Live updates" channel (default importance). The entry has a
    progress bar, `onlyAlertOnce`, a chronometer countdown and
    `timeoutAfter`. "Stage N of M" and the end time go into the text.
  - iOS: the sink starts an ActivityKit Live Activity through
    `live_activities`, held at 2.4.3 because 2.4.4+ needs
    permission_handler ^12, which paas_driver and supacharge cannot resolve.
    The SwiftUI widget is a scaffold in `templates/native/ios` and needs
    Xcode. The sink skips iOS until `LIVE_ACTIVITY_APP_GROUP` is defined.
* `LocalNotifications.ensureInitialized()` and `LocalNotifications.plugin`.
* Requires base_sdk >= 1.76.0.
* Tests: `test/device_live_activity_sink_test.dart`.

## 1.18.0

* feat(comms): ask for notification permission after a successful sign-in,
  in every app that composes comms_sdk. New `PushPermissionPrompt`, wired by
  the new `comms-push-permission-on-sign-in` boot hook into base_sdk's
  `SessionStartHooks`, which auth_sdk runs once a session is established.
  Skips demo sessions (`DemoSession.demoActive`), and asks at most once per
  install: a LocalStorage flag (`comms.push_permission`) is set once the OS
  was actually asked, so an unsupported platform or a failed request tries
  again at the next sign-in. The prompt itself still goes through
  `PushPermissionService`. Requires base_sdk >= 1.75.0; fires only with
  auth_sdk >= 1.15.0 (older auth_sdk never runs the hooks, so nothing
  changes there).
* Tests: `test/push_permission_prompt_test.dart`.

## 1.17.0

* Demo runs the real `SettingsRepository`. `CommsSdkDependencies` registers it
  directly and registers `assets/demo/comms` with base_sdk's `DemoFixtures`;
  base_sdk 1.73.0's `DemoGatewayInterceptor` answers each cmd it sends from
  `templates/assets/demo/comms/<cmd>.json` (installed to `assets/demo/comms`)
  during a demo session. An unknown cmd fails with `DemoFixtureMissing`.
* Deleted `MockSettingsRepository`, the `DemoSession` flip listener and
  `CommsSdkDependencies.stopFollowingDemoSession`; the fixtures carry the data
  the mock served. Needs base_sdk 1.73.0.

## 1.16.1

* Dark mode: hardcoded light fills and dark ink now follow the active theme
  through AppStyle.surfaceFor/cardFor/inkFor/secondaryInkFor/strokeFor(Theme.of(
  context).brightness), and builds read the theme from Theme.of(context) instead
  of static AppStyle reads. Brand fills, white-on-primary and textGrey are
  unchanged.

## 1.16.0

* Changed: demo repositories follow the runtime demo session (phase 2 of
  "demo login in production", Ray 2026-09-08). `CommsSdkDependencies.register`
  picks `MockSettingsRepository` or `SettingsRepository` from base_sdk's
  `DemoSession.demoActive` - a demo BUILD (`--dart-define=IS_DEMO=true`,
  exactly as before) OR a demo SESSION (a server-marked demo account
  signed in on a real build) - instead of the compile-time constant alone,
  and re-registers the `SettingsRepositoryFacade` singleton when
  `DemoSession.instance` flips: a demo account signing in after boot gets
  the fixtures, a sign-out ending its session gets the real repository
  back. One listener per container however often `register` is called;
  a facade a host wired before this hook is never replaced. The
  currencies and notification repositories have no demo twin and are
  unchanged. Requires base_sdk >= 1.62.0. Test-only
  `stopFollowingDemoSession(getIt)`.
* Tests: `test/comms_di_demo_test.dart` - real repository when the
  session is off, the demo twin after `activate()`, real again after
  `clear()`, the twin from registration when the session is already on,
  a host's own registration untouched across flips.

## 1.15.3

* Fixed: the Languages sheet (`LanguageScreen`) painted a light surface
  regardless of theme. `AppHelpers.showCustomModalBottomSheet` paints the
  sheet route transparent and expects the modal to bring its own surface, so
  the `isDarkMode` flag 1.15.2 started passing from the tour never reached
  the paint - guided tour run 34112448075 still captured a light sheet over
  a dark Kitchen page (`16-comms_language.png`). The sheet now resolves
  `AppStyle.isDark ? AppStyle.surfaceDark : AppStyle.bgGrey` (the pair
  base_sdk's `EditProfileScreen` uses) and draws its title in
  `AppStyle.textPrimary`.
* Fixed: the sheet capped itself at 30% of the window height, which on the
  tablet leg (END-anchored narrow panel) pushed the Save button below the
  fold. The cap is gone; the helper's own window-height constraint still
  bounds the sheet and long language lists still scroll.

## 1.15.2

* Fixed: the `comms_language` tour step opened the language sheet with
  `isDarkMode: false`, so the still captured a light sheet inside a tour the
  shells now start dark. The sheet follows `LocalStorage.getAppThemeMode()`,
  the theme the tour is actually running in.

## 1.15.1

* Fixed: privacy policy and terms of service placeholder copy in the mock
  settings repository no longer reads as demo text (rendered by corporate's
  policy page).

## 1.15.0

* `PushPermissionService` — the single guarded entry point for the OS
  notification-permission prompt (`src/common/services/push_permission_service.dart`,
  exported). comms_sdk owns push in every composition, so the guard around
  `FirebaseMessaging.requestPermission` lives here instead of being re-typed
  at each shell's call site.
  * Guided tour run 33476454451 failed both `paas_manager` legs with
    `[firebase_messaging/unknown] A request for permissions is already
    running, please wait for it to finish before doing another request.`
    The tour signs in twice; the second shell mount fired a second
    `requestPermission` while the first was still pending on the OS prompt,
    and the platform channel refused it. The shells did not `await` the
    call, so the exception surfaced as an UNCAUGHT async error that their
    surrounding `try`/`catch` could never see — in `flutter test` that is a
    hard failure.
  * The service carries BOTH halves of the fleet guard idiom already used by
    comms' own `comms-firebase-fcm-boot` hook — the android/iOS/macOS
    platform allowlist (never web; Windows keeps the
    `DesktopNotificationPoller` path) and the fail-open `try`/`catch` that
    `debugPrint`s the detail instead of propagating.
  * On top of that it de-duplicates IN-FLIGHT requests: a concurrent caller
    joins the pending request instead of starting a second one. The first
    request is never suppressed — a single sign-in on a real device behaves
    exactly as it did before, and Android notification permissions are not
    silently disabled for anyone.
  * Pending state is cleared in a `finally`, so a denied, failed or
    synchronously-throwing request cannot latch the guard and leave
    notifications permanently un-requestable for the rest of the process.
  * Purely additive: no manifest key, `cmd`, payload shape or existing Dart
    API changed, so every composed shell keeps compiling untouched. Shells
    adopt it by swapping their raw `FirebaseMessaging.instance.requestPermission`
    call for `PushPermissionService.request()`.

## 1.13.0

* The manager NOTIFICATION LIST adopts the standard list language
  (approved design strip frame 38b, Ray 2026-08-30 12:23Z: "33 list
  language = STANDARD for all lists ... the All/Unread tabs are IN").
  The shipped page was an undesigned white `ListView` whose only
  read-state affordance was the per-row dot, with "Read all" riding a
  bottom overlay ABOVE the floating nav — a placement that collides with
  the two-state nav's corner back pill.
  * New `src/common/presentation/notifications/notification_list_language.dart`
    (exported): `NotificationReadFilter` — the All/Unread read-state
    filter (chip 707, the genuinely new affordance Ray ruled IN), whose
    Unread arm is exactly the shipped dot's condition (`readAt == null`);
    `NotificationRow` — the shipped row verbatim in the dark list dress
    (44 avatar or a tinted glyph for blog/system items, the client as
    "First L.", the body, the Jiffy `fromNow` time) with the shipped
    unread dot, read rows dimming to secondary (chips 704/705);
    `NotificationReadAllAction` — Read all as a HEADER action (chip 706).
  * The installed `notification_list_page.dart` is rebuilt on those
    pieces plus base_sdk's list language: header count pill "N unread"
    (700), the filter tabs, rows in plane-aligned columns, and the corner
    back pill (347 — the shipped pill sat bottom-CENTRE). The list
    declares TWO planes; a tapped notification's order detail lands in
    the LAST plane as a pane, and on one plane it stays the shipped
    bottom sheet.
  * `jiffy` joins the dependencies (the row now formats its own relative
    time inside the SDK).
  * Requires base_sdk >= 1.46.0 (the list language).
  * Test: `notification_list_language_test.dart` — the read-state split
    and its per-tab counts, the "First L." name shape, the unread dot's
    two states, and the tinted glyph fallback.

## 1.12.0

* Floating-nav back conversion (approved design strip section 12, "no
  double back buttons" — base_sdk 1.39.0 / core#125): `SettingPage` and
  the driver/manager `notification_list_page` templates replace their
  standalone `PopButton` with the shared `FloatingBottomNav` carrying
  only the leading back segment — one back per screen. The notification
  pages' read-all button rides in the same bottom overlay, above the
  pill. Back-only (empty tab list) because these pushed routes cannot
  reach their host app's root tab set from this SDK.

## 1.9.0

* Broken-endpoint fix sweep: the notification, settings, and currencies
  repositories now call the backend through base_sdk's universal
  `PlatformGateway` (`api.notification.*`, `api.system.*`,
  `api.admin_content.get_admin_faqs`, `api.page.get_page` cmds — the
  comms/base `manifest.json` whitelisted-method aliases with the
  `{app_name}` segment dropped) instead of the previous direct
  `/api/method/paas.api.*` dotted paths, several of which pointed at
  module paths that do not exist in the composed app
  (`paas.api.user.user.*`, `paas.api.system.system.*`, short
  `paas.api.<fn>` names). `get_mobile_translations` is deliberately left
  as a direct call — its alias-key row belongs to the protocol
  lock-regen thread.

## 1.7.1

* Freezed 3 follow-through for the installed notification template (the fleet
  migration covered `lib/src` only): `NotificationState` migrated to the
  `abstract class` form and `notification_notifier.dart` given the direct
  `package:base_sdk/src/handlers/api_result.dart` import that brings the
  legacy `when`/`map` extensions into scope. No behavior change.

## 0.0.1

* TODO: Describe initial release.
