# Blind mode: rules (blind_mode.dart)

Blind mode is comms_sdk's: it only works where the person talks to someone, and
only the Sticks app switches it on, so base_sdk doesn't make every app carry it
(queue item 304, Ray 2026-12-22: "Move it"). First built in the Sticks app,
where Ray set these rules:

- One person to talk to, no typing (Ray, 2026-11-11). Everything is said
  aloud and felt as buzzes; the screen is for a sighted helper.
- Volume down talks (or cancels), volume up sends (or repeats the last
  reply); holding both for three seconds leaves. A tap anywhere also talks,
  so it works with TalkBack's double tap. A minute idle sleeps.
- It has to work with no screen reader on, too: an app gives the phone's own
  voice (`BlindModeScreen.voice`, `BlindOnePressScreen.voice`), because an
  announcement is only said by a screen reader. With one on, only that one
  speaks. A press stops what is being said. Android lets an app use the
  phone's voice and ears only when its manifest looks for them (Sticks:
  `android_manifest_xml` in agent_sdk's manifest, queue item 234).
- Never silent: without a connection at the start it says that something is
  wrong, and starts by itself once there is one.
- Off by default: an app switches it on for itself with `blindModeSwitchedOn = true`
  (Ray, 2026-12-20: "I don't know how others will use it"). Only the Sticks
  app does. Android only (volume keys and the phone's speech): `blindModeOffered`.
- On a call from a chat (Ray, 2026-11-27) the same session listens again by
  itself after each reply, and the other side greets out loud (2026-11-28).
- The app gives who blind mode talks to (`BlindPartner`), the ears
  (`BlindEars`, also used by `ChatDictation`; comms has no speech recognizer, so every app is not
  given microphone and speech permissions) and, if it likes, its fonts
  (`BlindLook`). What only one app has (the Sticks app's Stick picker,
  its call bar, Android call and keep-alive service) stays in that app.
- Words are in `blind_words.dart` (`BlindWords`), bundled in
  `comms_en_translations.dart` and `comms_af_translations.dart`.

# One press: rules (one_press.dart, one_press_page.dart)

One press makes an app the phone's assistant app, so holding the assistant
button opens it from any other app. It came from the Sticks app (queue item
314). Ray, 2026-12-22: "Can only move if you think other apps can use it.
Existing or idea", then "Bible I think will use it".

- Off by default: an app switches it on for itself with
  `onePressSwitchedOn = true`. Only the Sticks app does. Until then `OnePress`
  never calls the phone. A phone has one assistant app at a time, so an app
  switches it on only when it means to be that app.
- Turning blind mode on also sets up one press (Ray, 2026-12-19), in an app
  that has both on: `BlindModeSetting.set(id, onePress: true)` keeps the step
  and the app shows `BlindOnePressScreen` while `onePressPending`.
- The words are in `one_press_words.dart` and name no app. The app gives its
  name, and says in its own words what a press opens (`OnePressPage`).
- An app that wants one press adds, in its own home SDK or shell:
  1. `onePressSwitchedOn = true`, where it starts (Sticks: `SticksScope`).
  2. The assistant entry in its own Android manifest. It stays with the app,
     because a phone lists every app that has it as an assistant:
     `<activity-alias android:name=".<App>Assist"
     android:targetActivity=".MainActivity" android:exported="true">` with an
     intent filter for `android.intent.action.ASSIST` and category `DEFAULT`
     (Sticks: `SticksAssist` in agent_sdk's manifest, `app_type.sticks`).
  3. `OnePressPage` in its settings, shown only while `onePressOffered`, and
     `BlindOnePressScreen` before blind mode if it has blind mode.
  4. What a press opens: `OnePress.launched()` on start and on resume, in
     the pages people download and tested there (Sticks: `SticksHome`).
  5. An app shell with its own copy of `MainActivity.kt` and
     `proguard-rules.pro` needs base_sdk 1.135.4's, which name
     `OnePressBridge` and keep a press that comes while the app is open.
- `OnePressBridge.kt` is installed with comms_sdk, but with no manifest entry
  and nobody asking it does nothing.
