## 1.16.4

- fix: a product made without signal keeps its time in UTC, as the server does. Needs base_sdk 1.141.0, so base goes first (queue item 550). Built by Claude Duet.

## 1.16.3

- The old edit product sheet, replaced by the edit page, is gone. Nothing opened it (queue item 376). Built by Claude Duet.

## 1.16.2

- The small spinners (pressed buttons, uploads, refresh and saving lines) shimmer instead, in the colour of the text beside them (Ray 2026-12-22: "no spinners, shimmers only"). Uses `ShimmerMark` from base. Built by Claude Duet.

## 1.16.1

- Page and section loading shows shimmers in the shape of what is coming, never a spinner (queue item 375).

## 1.16.0

- Every AppHelpers.showAlertDialog call opens showAppSheet directly; base_sdk 1.125.0 deletes showAlertDialog (no aliases). Same look.

## 1.15.0

- feat: every sheet and question (product page and manager food, addon and extras sheets) opens through base_sdk's shared app sheet (showAppSheet / askAppConfirm, app_sheet.dart) in the app's own light and dark colours; the old showCustomModalBottomSheet / showCustomModalBottomDragSheet calls, AlertDialogs and ModalWrap / ModalDrag shells are gone (Ray, 29 Nov: no old-style modals). Needs base_sdk 1.118.2.

## 1.14.0

- feat: extras group and item delete confirms and their entry points use the shared app sheet (no AlertDialog or old modal). Needs base_sdk 1.118.2.

## 1.13.5

- feat(i18n): Afrikaans copy for 37 translation keys this SDK uses and English copy for 37, so both languages are complete. No behaviour change in English except proper wording where a key was humanized.

## 1.13.4

- fix(catalog): `FoodsBody` owns its product `RefreshController`. On a split-pane width, opening Quick stock rebuilds the catalog into a new plane while the old one is still mounted, and the shared page controller crashed with pull_to_refresh "Don't use one refreshController to multiple SmartRefresher" (tour 1114b manager tablet 15-quick_stock). The page's scroll listener also skips while two lists are attached.
- fix(catalog): the phone products list fades out above the floating nav pill (base_sdk `FloatingNavFold`) and its bottom padding lets the last card scroll clear (tour 1114b manager 12-menu).
- fix(edit product): the header shows "Edit product" with the product name on its own line (up to 2 lines) instead of one ellipsized line; the description field wraps up to 4 lines (needs base_sdk 1.111.1 `UnderlinedTextField.maxLines`) (tour 1114b manager 14-product_detail).

## 1.13.3

- fix(loading): page-level spinners replaced by the base_sdk shimmer `Loading()` (Ray, 2026-11-13: "Remove spinners where you can and use shimmers in the apps").

## 1.13.2

- fix(manager): the phone add-product sheet follows the app theme (`ModalWrap(themed: true)`, picture card on `cardFor`/`inkFor`, tab bar on theme ink). The white sheet in the dark app left the field labels nearly invisible.

## 1.13.1

- chore(compliance): compliance-ignore comments with reasons for the sdk_validator --compliance findings; no behaviour change.

## 1.13.0

* feat(manager): the add-product form can open with a barcode prefilled, for merchants_sdk 1.38.0's till prompt on an unknown scan. `CreateProductModal.open(context, {barcode})` opens the form at any width: the bottom sheet on a phone, `ProductEditPage.openCreate` at plane widths. The foods tab's "+ New product" now calls it too (same behaviour as before). With a barcode the details form shows a Barcode field holding it (new tr_key `barcode`); it is saved the way the form already sent its code (`sku` on create).

## 1.12.9

* fix(tour): `product_detail` taps the second product card on wide screens. The catalog auto-selects the first product on load, so tapping that card again changed nothing and the tablet still repeated the menu byte for byte. No version bump (tour only).

* fix(codegen): `json_serializable` dev dependency raised from `^6.8.0` to `^6.13.0`. A standalone build_runner of this SDK resolved json_serializable 6.11.4 against source_helper 1.4.0 and analyzer 10.2.0, which both define `toStringNonNullable` on `TypeParameterType`, so the build script did not compile (exit 78) and `product_state.freezed.dart` was never written. A host app that re-extracted this SDK (paas_customer, after the 1.12.8 bump) then failed to compile every `ProductState` getter. Checked locally: `flutter pub get` now resolves json_serializable 6.15.2 and `dart run build_runner build` writes `product_state.freezed.dart`.

## 1.12.8

* feat(tour): the products tour fragment gains `product_detail` (card tap; fills the detail plane on wide screens, a no-op on a phone), `quick_stock` (the Stock button's quick-adjust) and a close step. `ProductPage` is the customer marketplace's page, not a manager screen. No version bump (tour only).

* chore(guide): version for the coach-mark guide mounted on this SDK's primary page (base_sdk GuideHost and GuideAnchor). The mount landed without a version change. Needs base_sdk >= 1.92.0.

## 1.12.7

* fix(wiring): declare `EmbeddedWidgets.productScreen` (the product sheet), implemented by `ProductScreen`. Tapping a product in a shop or in search threw a `StateError` in the customer app, because no SDK declared it.

## 1.12.6

* fix(manifest): install the demo fixtures only in marketplace apps
  (`app_types`: customer, driver, manager; Ray, 2026-10-05). Supacharge and
  other non-marketplace shells no longer get `assets/demo/products/`.

## 1.12.5

* fix(manifest): remove the duplicate empty top-level `installs` key that
  overrode the demo-fixture install, so composes copy
  `templates/assets/demo/products` to `assets/demo/products` and the
  registered `assets/demo/products/` entry is no longer empty.

## 1.12.4

* fix(theme): widgets read their surface, card, stroke and ink colours from Theme.of(context) at build time (AppStyle.surfaceFor/cardFor/cardAltFor/strokeFor/subtleStrokeFor/inkFor/secondaryInkFor/faintFor) instead of the AppStyle.isDark-resolved statics, so a live dark/light switch restyles open pages instead of leaving the old mode's colours (Ray, 2026-10-04).

## 1.12.3

* fix(icons): every icon is Remixicon (`package:remixicon`, `Remix.*`), the
  fleet's one icon set. Material `Icons.*`, `CupertinoIcons.*` and
  `flutter_remix` uses are replaced with their Remixicon equivalents;
  `flutter_remix` is dropped and `remixicon: ^1.4.1` is required. Icons only.

## 1.12.2

* fix(manager): `updateStocks` and `updateExtras` reach the new products
  server methods through the gateway (`api.stock.update_product_stocks`,
  `api.product_extra.update_product_extras`) instead of the dead
  `paas.api.seller_product` path (fixplan M20).
* fix(gallery): image upload posts multipart to core's fleet endpoint
  `/api/v1/method/<uploadAppPrefix>.api.upload.upload_file` (overridable
  `GalleryRepository.uploadAppPrefix`, default `rcore`) instead of stock
  `/api/method/upload_file`, and reads the returned `file_url`. It stays a
  direct call because multipart cannot ride the gateway envelope.

## 1.12.1

* fix(manifest): install the `assets/demo/products` fixtures from the top-level
  `installs` instead of one `app_type` block, so every compose that
  registers the `assets/demo/products/` pubspec entry also has the directory
  behind it (flutter failed with "unable to find directory entry").

## 1.12.0

* feat(demo): demo runs the real repositories through base_sdk's
  `DemoGatewayInterceptor` (requires base_sdk >= 1.73.0). The DI hooks
  register only the real repositories and register the
  `assets/demo/products` fixture directory; every platform cmd a demo session
  sends is answered from `templates/assets/demo/products/<cmd>.json`, and an
  unknown cmd fails loudly with `DemoFixtureMissing`.
* Removed: `MockProductsRepository`, `MockCategoriesRepository`,
  `MockBrandsRepository`, `DemoSellerProductsRepository`,
  `DemoSellerCatalogRepository`, and the demo-session swap code that chose
  them.

## 1.11.1

* fix(theme): surfaces, cards, ink and strokes now follow the app's light/dark
  mode instead of hardcoded light colours or static theme reads.

# Changelog

## Unreleased

* fix(tour): `product_detail` only tapped `ProductCatalogCard` (the wide grid card). A phone draws `ProductCatalogTile`, so the tap never fired and the still repeated `menu` byte for byte. The step taps whichever is on screen and a new `product_detail_close` step pops the edit page a phone tap pushes. No version bump (tour only).

## 1.11.0

* feat(demo): demo repositories follow the runtime demo session. base_sdk
  1.61.0's `DemoSession` adds the runtime half of the demo switch (a
  server-marked demo account signs in through the real login and the app
  serves that session from the same fixtures the tour uses; nothing on
  screen changes). `ProductsSdkDependencies` now chooses its five demo
  twins (products / categories / brands and the seller products / catalog
  seams) by `DemoSession.demoActive` (a demo build OR a demo session) at
  registration, instead of the compile-time `AppConstants.isDemo` alone,
  and adds ONE listener on `DemoSession.instance` (once, guarded) that
  drops and re-registers exactly the singletons it registered itself when
  the switch flips - after a demo login, before routing, and back on
  sign-out. A host's own registration of the same facade is never
  swapped; a flip before the first `register` call is a no-op; nothing in
  the re-register can throw. Requires base_sdk >= 1.61.0. No screen,
  string or tour fragment changes. `test/demo_session_di_test.dart`
  covers the three states and guards that no `AppConstants.isDemo` read
  remains in lib/ or templates/.

## 1.10.1

* fix(demo): demo stock SKUs stop announcing themselves as demo (Ray
  2026-09-03 21:45Z "demo in text or demo data is not needed").
  `DemoSellerProductsRepository` seeds `SKU-<id>` instead of
  `DEMO-SKU-<id>` for every product's stock and for the empty stock a new
  product gets - the product detail pane prints the SKU verbatim. Ids,
  titles, prices, quantities and counts are unchanged.

## 1.10.0

* THE ADD MOMENT on planes (approved frame 35a's "+ New product", chip 618,
  and section 35 decision-transfer item 2 — "a multi-tab form modal unfolds
  into side-by-side panes at plane widths (35b) and folds back to tabs on
  the phone (35d). Transfers to every 2+ tab modal fleet-wide."; Ray
  2026-08-29 15:41Z "approved: 7e, 11u,35a,35b,35c,35d,35e."). The shipped
  two-tab `CreateProductModal` was still opening as a bottom SHEET over the
  catalog at every width (tablet store still 11-add_product, fleet review
  2026-09-02); the edit form already took the 35b panes.
  * At two or more planes "+ New product" now pushes the SAME
    `ProductEditPage` route the Edit moment uses, with `product: null`:
    the shipped `CreateFoodDetailsBody` | `CreateFoodStocksBody` unfold
    into the Details | Stocks panes (rail | details | stocks at three
    planes, details | stocks at two), the origin catalog rail keeps plane 1
    with nothing highlighted, the nav folds to the corner back pill. No new
    page type, no new form: the create bodies, notifiers, validators and
    satellite picker sheets are the shipped ones.
  * The shipped create ORDER survives the fold: the modal kept its Stocks
    tab behind an `IgnorePointer` until the details save had created the
    product (stocks are saved against `createdProduct.uuid`). New
    `ProductFormSplit.stocksLocked` / `stocksLockedHint` draw that lock on
    the pane — dimmed and inert under "Save details first" until
    `createdProduct` lands — and on one plane keep the Stocks segment
    unselectable, hopping to it when the lock lifts (the shipped `onSave`
    tab hop). The stocks save pops the page exactly as it closed the sheet.
  * Phones are UNCHANGED: on one plane "+ New product" still opens the
    shipped `CreateProductModal` bottom sheet (the 12:02Z sheet fork —
    sheet = phone behaviour). Add-on and extras-group creates are
    single-tab CRUD satellites and stay sheets at every width (transfer
    item 3).
  * `CreateFoodDetailsBody.dark` (default false): on the dark pushed page
    the picker chevrons and toggle labels take the mode-resolving
    `AppStyle.textPrimary`; the sheet keeps its shipped ink.
  * Test: `add_product_plane_flow_test.dart` — 1280 / 800 / 393 logical
    (three planes / the fold / one plane): rail and form plane grants, the
    lock and its hint, the lift, the one-plane segment gate and hop, the
    pill; and the edit moment untouched (unlocked, no hint).

## 1.9.0

* Tablet fixes 2026-09-02 (manager tablet review against the approved
  renders). `CatalogHeader`
  (`lib/src/manager/presentation/catalog/catalog_header.dart`): the manager
  catalog's installed `foods_page.dart` template header now lays itself out by
  the planes it actually holds - span >= 2 the approved 35a single row, span
  == 1 on a multi-plane screen two rows (title + compact actions, then the tab
  pill), a single-plane screen the shipped phone row - with the tab pill
  always horizontally scrollable. At the two-plane fold the catalog keeps one
  393 px plane and the header used to overflow it by ~234 px; it no longer
  does. Test: `catalog_header_test.dart`.

## 1.8.1

* Demo seed data (`--dart-define=IS_DEMO=true`): `MockProductsRepository`,
  `MockCategoriesRepository` and `MockBrandsRepository` take their imagery
  from base_sdk's inline `DemoImages` instead of a public placeholder host.
  A demo build talks to no backend and the CI emulator that walks the guided
  tour has no dependable route to that host, so every seeded product,
  category and brand rendered as a broken-image glyph - which is what the
  published store screenshots showed.
* Same repositories, renamed seed strings (nothing removed): "Demo Product"
  -> "Flame-grilled beef burger", "Another Product" -> "Margherita pizza",
  "Adults Only Demo Product" -> "Craft lager 440ml" (still `isAdult: true`,
  still the 18+ badge/age-gate seed, now named for what it is), "Demo Brand"
  -> "Karoo Grill Co.", "Another Brand" -> "Highveld Dairy".

## 1.8.0

* Fix-wave 2026-09-02 (Dart SDK audit, G4 M20/M21, G3 M7). The manager
  product-authoring and catalog repositories no longer post to the dead
  per-method `/api/method/paas.api.seller_product...` URLs; they reach
  merchants' `seller_product.py` as `api.seller_product.*` gateway cmds with
  payloads shaped to the server signatures: `get_seller_products` /
  `get_seller_categories` / `get_seller_units` / `get_seller_extra_groups`
  (`limit_start` + `limit_page_length` paging), `get_product_details
  {product_name}`, `create_product {product_data}` (the exact cmd the offline
  outbox handler already replayed), `update_seller_product {product_name,
  product_data}`, `create_seller_category {category_data}`,
  `delete_seller_category {uuid}`, `{create,update,delete}_seller_extra_group`
  (`group_name` + `group_data`), `get_seller_extra_values {group_name}` and
  `{create,update,delete}_seller_extra_value` (`value_name` + `value_data`;
  the legacy bulk delete becomes one cmd per id).
* FLAGGED, not built: `updateStocks` and `updateExtras` have no whitelisted
  server method (seller_product.py's `update_product_stocks` /
  `update_product_extras` are un-aliased placeholders that answer
  `{status: true}` without touching data, so aliasing them would fake
  success). They stay on the dead path with a `TODO(fix-wave 2026-09-02)`.
* `dotted_border: ^2.1.0` added to pubspec (the manager multi-image picker
  template imports it; pinned from the pre-fork POS pubspec).
* Tests: `test/seller_repositories_gateway_test.dart` pins cmd + payload per
  rewritten call over a recording HttpService (no socket).

## 1.7.1

* `menu`'s tour caption keeps its wording and moves its highlight. The
  marked phrase was the whole list, "products, add-ons and extras" — and a
  highlight phrase never splits across a line wrap, so its chip measured
  1102px against a 936px wrap width and ran 94px off the 1080px canvas,
  cutting "extras" down to "extra" in the published Play still. The mark
  now sits on "Your whole menu", which is the caption's actual key phrase;
  the list stays, unmarked and wrapping normally. shared-workflows'
  assembler now fails the run on a row too long to fit, so this cannot
  silently return.

## 1.7.0

* `DemoSellerProductsRepository` + `DemoSellerCatalogRepository` — demo data
  behind the manager's foods tab. `ProductsSdkDependencies.register` now
  selects them over `SellerProductsRepository` / `SellerCatalogRepository`
  under `--dart-define=IS_DEMO=true`, the same `AppConstants.isDemo` ternary
  this SDK already applies to its customer-facing products, categories and
  brands facades. Nothing about the production path changed.
  * WHY: the guided tour runs the app in demo with zero backend calls, so
    the `menu` still was capturing three empty tabs.
  * WHAT THEY SERVE: six sellable dishes over three categories (Mains,
    Sides, Drinks), two add-ons, two extras groups (Heat, Portion), three
    units, and a sub-shop category pair — enough for the catalog strip, the
    add-ons tab, the extras tab and the create-product form's pickers to
    render stocked without spilling past one screen.
  * WRITES are acknowledged in memory: creating, editing, re-stocking or
    deleting during a tour sticks for the session and resets on the next
    launch. No HTTP client is ever constructed and nothing leaves the
    device.
  * The seeded dishes deliberately match orders_sdk's demo order board.
    Duplicated rather than shared (ADR-005).
* Tour fragment: the demo-grounding note and the `menu` caption no longer
  frame the screen as a brand-new shop's empty menu.

## 1.6.0

* The APPROVED product management + stock update surfaces (Ray 2026-08-29
  15:41Z "approved: 7e, 11u,35a,35b,35c,35d,35e." — coverage groups F + G,
  frames 35a–35e), replacing the light foods page + edit modal presentation
  with the settled plane-model workspace. Machinery is analyzable, tested
  package code under `lib/src/manager/` (orders_sdk 1.11.0 / kitchen_sdk
  1.3.0's architecture); the installed templates are thin glue plus the
  shipped form bodies re-dressed.
  * CATALOG (35a/35c): FoodsPage becomes a workspace whose catalog
    declares ALL planes (`CatalogPlaneFlow`, the kitchen's 13:06Z
    "takes all until another come" precedent) — grid over planes 1–2
    (span + 1 columns), search + category chips (the approved 11m
    language) + the Foods/Add-ons/Extras inner tabs with counts in the
    header, and the selected product's READ-ONLY detail in the last
    plane (`ProductDetailPane`) with wide-screen auto-select. Phones
    keep the one-plane list and the shipped tap-straight-to-edit — the
    tablet-only read stop is the approved deliberate asymmetry.
  * STOCK-STATE GRAMMAR (35a/35f, the parked paas_pos 32a idea landed):
    amber "Low · N left" badge + amber count BELOW 10, red badge +
    price-replacement AT 0, silence when healthy — thresholds are the
    named constant `kLowStockThreshold` (`StockGrammar`, unit-tested);
    card tint and pulsing icon deliberately NOT carried (badge + count
    color is the dark-language redraw).
  * PROFITABILITY STRIP (35a, the 14:51Z groundwork): Price · Cost ·
    Margin on the read detail, CLIENT-SIDE from the existing price +
    manager-only cost fields (`ProductMargin`, unit-tested; "cost not
    set" when cost is missing/zero, negative margins shown red). The
    revenue-aggregates endpoint stays group I's later work.
  * EDIT (35b/35d): tapping Edit pushes `ProductEditPage` as a REAL
    route over the whole shell (the 12:36Z nav fold; kitchen_detail_page
    precedent) — the form declares TWO planes and the shipped modal's
    Details|Stocks tabs unfold into side-by-side panes
    (`ProductEditPlaneFlow` + `ProductFormSplit`), the origin catalog
    keeping plane 1 as the compressed `CatalogEditRail` (12:26Z origin
    rule); one plane folds back to the segmented tabs. The shipped
    bodies keep their notifiers, validators, request shaping and
    satellite picker sheets UNCHANGED — presentation only moved to the
    dark language (units|kitchen, interval|min|max, tax|cost-with-helper
    row groupings; variant cards labelled by their extras combination;
    "+ Add variant" surfacing the notifier's existing `addEmptyStock`).
    EditProductModal stays in the tree but is no longer opened.
  * QUICK STOCK UPDATE (35e): the approved standalone counts-only
    surface group G never had — `QuickStockView` + `QuickStockNotifier`:
    a stepper per stock row, Low-stock/Out triage chips (triage judged
    on the LOADED quantity so a row stays put while being corrected),
    "Save N changes" batch save riding the EXISTING `updateStocks`
    endpoint per changed product (full rows resent with only quantities
    swapped — no new backend). Bottom sheet on phones; a pushed plane
    pane at plane widths (the 12:02Z sheet fork) with the corner pill.
  * The ~10 CRUD satellite modals (categories/units/kitchens/extras/
    addons) stay the sheets they were — reachable from the new surfaces,
    untouched (the decision-transfer rule: sheets overlay, never take
    planes). The create flow (CreateProductModal + FAB-dispatch
    siblings) keeps its shipped sheet shape, now opened from the
    header's "+ New product" (no FAB in the floating-nav language —
    merchants_sdk 1.14.1 retires the shell FAB on the foods tab).
  * Requires base_sdk >= 1.43.0; new manager tr_keys for the new
    surface language (see manifest).

* Tour fragment kept in step (the tour-sync rule): the add-product step's
  prose now points at FoodsPage's own "+ New product" header button — the
  same `Remix.add_line` tap target, so the step's dart is unchanged — and
  the header notes the shell FAB no longer covers the foods tab
  (merchants_sdk 1.14.1).

## 1.5.1

* Tour fragment: the foods step selects home-shell tab index 3
  (merchants_sdk 1.14.0 mounts the Kitchen tab at 2, shifting foods
  right; the fragment had already gone stale at index 1 when the
  POS-first shift moved foods to 2 — it was landing the tour on the
  order queue). No code changes.

## 1.5.0 and earlier

* See the repository history — this changelog starts at 1.5.1.
