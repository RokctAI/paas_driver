# Connection dot: rules (app_connection_dot.dart)

In base because every app talks to a server (queue items 162 and 295). First
built in the Sticks app, which uses it; keep its look when changing it. It
draws in the app's AppSheetLook and reads words through the app's own
`translate` (base's getTranslation by default).

- No words on screen: a still green dot while the server can be reached, a
  red one that blinks while it can't, and the count of messages waiting to
  send beside it. Screen readers hear it in words.
