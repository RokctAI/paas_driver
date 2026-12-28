# Viewers: rules

What a message or a page brings, shown to read: Markdown and a PDF card.
First built in the Sticks app, which uses both; keep its look when changing
one. They are in comms, not base, because only apps that show messages or
pages need them (queue item 295, Ray 2026-12-21: "Not everything needs to go
to base only what can benefit all"). Each draws in the app's AppSheetLook and
reads words through the app's own `translate` (base's getTranslation by
default). Their own words are in `viewer_words.dart`, bundled in
`comms_en_translations.dart` and `comms_af_translations.dart`.

## Markdown (app_markdown.dart; Ray, 2026-11-08 and 2026-11-09)

- A Markdown file or message reads formatted: headings, bold, italics,
  struck-out words, code with a copy button, lists, quotes, rules, tables.
- Web and email addresses and phone numbers are found as WhatsApp finds
  them and can be tapped; a file path is a link only when the app passes
  `onPath`. Anything it doesn't know shows as plain text.

## PDF card (app_pdf_card.dart; Ray, 2026-11-27 "thats fine" on the render)

- The top of the first page, the name and the page count; tapping opens it.
- The PDF library stays with the app that uses it: the app gives
  `readFirstPage` (Sticks uses pdfrx), so an app without PDFs builds none.
