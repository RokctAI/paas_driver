# Chat parts: rules

Chat parts any app's chat can use (queue item 161, Ray 2026-12-20: "If in
comms or base SDK not in agent they all get it", "Every SDK has
jurisdiction"). The Sticks app uses all four; keep its look when changing one.

## Swipe to reply (chat_swipe_to_reply.dart; Ray, 2026-12-17 and 2026-12-19)

- A chat keeps a small Reply button as well. On a phone a message can also
  be swiped right to reply; a computer only taps.
- While swiping, a round reply mark shows beside the message: dimmed until
  letting go would reply, then filled in the app's colour. It never shows at
  rest.

## Sending, Sent, Seen (chat_reached.dart; Ray, 2026-12-19)

- Only the person's newest message, while nothing from the other side is
  below it, shows how far it got: a small white dot and one word, Sending,
  Sent, then Seen. No ticks, and no mark under older messages.

## Voice typing and reading aloud (chat_dictation.dart, chat_read_aloud.dart)

- The speech plugins stay with the app that uses them: the app gives
  ChatDictation its ears (blind mode's BlindEars) and ChatReadAloud the sound
  of each piece, so an app without voice builds no speech plugin.
