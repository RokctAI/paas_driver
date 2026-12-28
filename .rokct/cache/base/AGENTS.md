# base_sdk: what belongs here

Ray, 2026-12-21: "Not everything needs to go to base only what can benefit
all... if we putting everything in base we are letting everyone carry all bags
even if they need two."

- A feature goes in base only when every app benefits from it (sign-in
  renewal, the connection dot, the update notice, rating the app).
- Anything else goes to the SDK whose job it is: messages, chat and
  notifications in comms_sdk, the business's books in erp_sdk, sign-in steps in
  auth_sdk. What only one app draws stays in that app.
- Picture files and plugins weigh the most: every app that composes base
  carries them, used or not.

# Times from the server (queue item 550)

- When something happened or runs out (created, changed, any "..._at") comes on
  the server's clock, UTC, mostly without saying so. Never `DateTime.parse` it:
  that is two hours early in South Africa. Read it with `StoredTime.moment`,
  show it with `StoredTime.wall`, and send or keep one with `.toUtc()`.
- A time somebody typed (a booking, a delivery slot, a birthday) is already the
  time on the business's wall: plain `DateTime.parse`.
- Web pages: `storedMoment` in base's `app/lib/stored-time.ts`.
- Test it as a phone in Musina: `ask.py <sdk> --zone Africa/Johannesburg`.

## A change under `templates/` can stop the other apps

Each app repo keeps its own copies of some of the native files here (`templates/android/`, and desktop_sdk's and others' the same
way), and an app stops being put together when its copy is older. One new line in `MainActivity.kt` and `proguard-rules.pro` kept
six apps from being released for two days (24 December 2026, agent queue item 1034). So with a change to a native template:

1. Ask `ask.py --calls --ref core=<branch>` (The-Rokct-Protocol, `tools/sdk_tests`; every other test run answers it too). `apps`
   names each app that would stop, and the details say which file and what to do.
2. Make a branch in each of those apps, ask again with `--ref <app>=<branch>` for each, and merge them right after this one, with
   `[skip ci]`: nothing is published.
