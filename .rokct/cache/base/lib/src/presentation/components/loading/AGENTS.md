# Loading states: rules (Ray, 2026-11-29)

- A shimmer copies the real page block for block, built from
  `skeleton.dart` (Skeleton, SkeletonBox, SkeletonText, SkeletonListTile).
- Known fixed text is written as is; icons and pictures are blocks in the
  card colour (never white on dark); the floating nav is mimicked too.
- Each widget has its own shimmer (Marketplace home is the model).
- No generic three-bar shimmers or spinners. Renders and tours show demo
  data, never shimmers.
