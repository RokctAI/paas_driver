# Floating nav: rules

## Warnings and notices (Ray, 2026-12-06)

- A warning takes ONE line: a short message with its number ("Storage 86%
  full", "Subscription due"), then the action button and the close cross on
  the same row. A longer message ends in an ellipsis; it never wraps.
- Notices sit INSIDE the nav, never as a strip on top of it: above the tabs
  in the tab pill (`FloatingNavTabsMode.notice`) and at the top of the chat
  box (`FloatingNavControlsMode.notice`).
- The tab pill grows UP only, never sideways. Without a notice the pill is
  unchanged.
