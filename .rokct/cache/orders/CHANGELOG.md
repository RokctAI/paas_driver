## 1.36.4

- fix: when an order, a parcel, a load or a refund was made reads on the business's own clock, two hours early before, also in the cards' "x min ago", their order and the lock screen's order. An order made without signal keeps its time in UTC, as the server does. Needs base_sdk 1.141.0, so base goes first (queue item 550). Built by Claude Duet.

## 1.36.3

- Old screens that nothing opened are gone: the old Orders and Parcels tabs page, the old card payment page at checkout, and the four order lists the board replaced. No screen a person can open changes (queue item 376). Built by Claude Duet.

## 1.36.2

- The small spinners (pressed buttons, uploads, refresh and saving lines) shimmer instead, in the colour of the text beside them (Ray 2026-12-22: "no spinners, shimmers only"). Uses `ShimmerMark` from base. Built by Claude Duet.

## 1.36.1

- Page and section loading shows shimmers in the shape of what is coming, never a spinner (queue item 375).

## 1.36.0

- Every AppHelpers.showAlertDialog call opens showAppSheet directly; base_sdk 1.125.0 deletes showAlertDialog (no aliases). Same look.

## 1.35.0

- feat: every sheet and question (order, parcel, board-map and manager create-order/details sheets) opens through base_sdk's shared app sheet (showAppSheet / askAppConfirm, app_sheet.dart) in the app's own light and dark colours; the old showCustomModalBottomSheet / showCustomModalBottomDragSheet calls, AlertDialogs and ModalWrap / ModalDrag shells are gone (Ray, 29 Nov: no old-style modals). Needs base_sdk 1.118.2.

## 1.34.0

- Manager board, list mode, order history, loads and drivers load as shimmering cards shaped like the real ones, not a spinner. Needs base_sdk 1.120.0.

## 1.33.0

- feat: auto-order top-up question, remove-driver confirm and close-load confirm use the shared app sheet (no AlertDialog). New tr_key orders_auto_order_top_up_body (en, af) replaces the hardcoded English body. Needs base_sdk 1.118.2.

## 1.32.4

- Tablets: manager and customer pages keep a readable width or are marked single plane.

## 1.32.3

- feat(i18n): bundled Afrikaans (and missing English) copy for every translation key this SDK uses, so both languages are complete.

## 1.32.2

- feat(render): orders.render.yaml also binds the manager tour steps order_pos_products, order_history, order_loads, order_issue_load and order_shop_drivers.

## 1.32.1

- fix(render): drop the customer_order_tracking render binding; its live map is a platform view that cannot draw in the render test and left a timer running, which failed the test and blocked the paas_customer tour. The tour screenshot still covers it.

## 1.32.0

- feat(i18n): hardcoded UI copy goes through trkeys (Ray, 2026-11-20): 11 new `orders_*` tr_keys with bundled English and Afrikaans copy.

## 1.31.12

- chore(render): render fragment `templates/render/orders.render.yaml` binds the customer order steps (customer_orders, customer_order_tracking) to their route views, order 3 for tracking, so the render strip can draw them from the tour plan. Templates only; no code change.

## 1.31.11

- fix(pos cart): the `FoodStockItem` qty badge sizes to its label and is inset from the row edge, so "2 each" is no longer clipped on the left; the product name wraps to 2 lines (tour 1114b manager 19-order_pos_cart).
- fix(pos cart): the order pane shows an empty-cart state and always shows the subtotal row (summed from the cart while no calculation has landed), so the tablet walk-in third pane is no longer blank (tour 1114b manager tablet 18-order_pos_products).
- fix(issue load): the footer keeps room for the floating Back pill, which covered "Issue to driver" (tour 1114b manager 25-order_issue_load).

## 1.31.10

- fix(pos cart): `FoodStockItem` reads the product from the cart line itself when the row is a cart stock rather than a calculation echo. It only read the echo's nested `stock.product`, so a cart row (the pane's fallback since 1.31.9, because the demo calculation echoes no stocks) showed no name, no image, and the shelf quantity in the badge: "40 / R89.00" (tour 1114, 19-order_pos_cart). The badge now shows the ordered count; the row follows the theme (card surface, mode ink) instead of a pinned white band.
- fix(place order): the delivery-time page fits Total above the docked Place order row on a phone: the breakdown card drops its "Total" heading (its last row already says Total) and the cards tighten their padding and row gaps, so Discount and Total no longer sit under or clip at the docked row (tour 1114, 23-order_pos_delivery_time).

## 1.31.9

- fix(pos): Place order docks under its cards so Total is not covered by the button, offline note or Back pill, and the summary is titled "Total" instead of "Payment - R"; walk-in product rows follow the theme (no white rows or black image boxes on dark); the POS cart lists the cart's own lines when the calculation echoes none, and its subtotal ends above the Next | Back row (tour 1113b).

## 1.31.8

- fix(loading): page-level spinners replaced by the base_sdk shimmer `Loading()` (Ray, 2026-11-13: "Remove spinners where you can and use shimmers in the apps").

## 1.31.7

- fix(manager/pos): `ProductData.unitId` is a `String?` (docname). The `int?` field threw on the demo and live `unit_id` strings, failing the whole `get_seller_products` parse, so the walk-in grid, its cart and `/load/issue` showed no products.
- fix(manager/pos): shipping, select-user, select-section and place-order pages use the theme's `cardFor`/`inkFor`/`surfaceFor` colours instead of fixed white/black; labels, the customer field, delivery time and payment names now read in the dark app.
- fix(manager/pos): delivery-type rows wrap/ellipsize their text instead of overflowing (RenderFlex stripes).
- fix(manager/pos): the payment summary title shows the shop currency symbol (stored currency, or the demo rand) instead of a hard-coded `$`; the phone foot leaves room so Total is not hidden under Place order.
- feat(i18n): boot hook `orders-en-bundled-translations` registers an English fallback for the legacy `spproximate_preparation_time: ` key: "Approximate preparation time:".

## 1.31.6

- chore(compliance): compliance-ignore comments with reasons for the sdk_validator --compliance findings; no behaviour change.

## 1.31.5

* fix(orders): eight order and parcel modal roots (payment method, promo code, age verify, delivery time, refund, auto order, rating, parcel payments) now paint `AppStyle.surfaceFor(Theme.of(context).brightness)` instead of a fixed light grey, and their near-black body text uses `inkFor`. Dark-mode legibility of the remaining grey text is not verified on a device.

## 1.31.4

* fix(tour): shorten the `order_shop_drivers` caption's highlight phrase to "the drivers". The longer phrase did not fit one row on the phone canvas (280px past the 936px wrap width), which aborted the phone leg's assemble step. A highlight never splits across rows.

## 1.31.3

* fix(tour): shorten the `order_issue_load` caption's highlight phrase to "issuing". The longer phrase "issuing takes it off the shelf" did not fit one row on the phone canvas (113px past the 936px wrap width), which aborted the phone leg's assemble step, so the feature graphic and store stills were never written. A highlight never splits across rows.

## 1.31.2

* fix(tour): shorten the `order_pos_products` caption's highlight phrase to "pick from your menu". The longer phrase did not fit one 64px row on the phone canvas (24px past the wrap width), and a highlight never splits across rows. No version bump (tour only).

* fix(manifest): remove the duplicate empty top-level `installs` key that overrode the demo fixture install. Manifest only.

## 1.31.1

* feat(tour): the orders tour fragment now tours the POS create-order flow: `/order-products`, `/order` (the cart is filled through `orderCartProvider`), `/shipping-address`, `/select-user`, `/select-section`, `/delivery-time`. The product grid and customer picker were already answered by products_sdk and merchants_sdk demo fixtures; the section picker gets the new fixture `api.seller_operations.get_seller_sections.json`. `/select-table` (needs a section argument) and `/select-address` (a Google map) cannot be reached by path and stay out. No version bump (tour and fixtures only).

* feat(tour): the orders tour fragment gains `/load`, `/load/issue` and `/load/drivers` steps, so every manager route of this SDK except the POS create-order flow is toured. The three load fixtures (`api.order.load.get_shop_loads`, `list_shop_deliverymen`, `api.shop_drivers.list_shop_drivers`) were empty lists and now carry a fictional shop's open and closed loads and driver roster; `get_shop_loads` answers by `payload.status`. Covered by `test/demo_fixtures_real_repository_test.dart`. No version bump (tour and fixtures only).

* chore(guide): version for the coach-mark guide mounted on this SDK's primary page (base_sdk GuideHost and GuideAnchor). The mount landed without a version change. Needs base_sdk >= 1.92.0.

## 1.31.0

* feat(manager): declares the manager mode action rokct.intent.action.MANAGER on an activity-alias (manager flavor). The launcher finds an installed manager app by that action, not by a configured package name (launch_sdk 1.27.0).

## 1.30.0

* feat(manager): sales for a shop still pending approval wait on the device.
  The backend refuses them with `SHOP_PENDING_APPROVAL`, and
  `OrderCreateSyncHandler` answers `SyncResult.held`. The sale stays queued
  without spending its retry attempts, and syncs once the shop is approved.
* feat(manager): a queued sale can move on the board. `updateOrderStatus` on
  an `offline:` id updates the stored sale, and the sync sends the status
  the sale is in when it syncs. Every column lists the queued sales in its
  own status. Before, they all sat in New.
* test: the manifest-version check reads `pubspec.yaml` rather than a
  hard-coded number that had gone stale.
* Requires base_sdk >= 1.88.0.

## 1.29.4

* fix(wiring): declare `EmbeddedWidgets.orderMap`, implemented by `OrderMap`. The shop info page threw a `StateError` in the customer app, because no SDK declared it.

## 1.29.3

* fix(deps): the `comms_sdk` dev dependency now uses the sibling path
  `../comms` (the `.rokct/cache` layout) with a `dependency_overrides` entry
  for the workspace checkout (`../../../core/comms/dart`), the same
  convention as `base_sdk`. A vendored copy of orders_sdk now resolves on
  its own, so the composer's freezed codegen runs in it.
* fix(analyze): orders_sdk analyzes with 0 errors against base_sdk from
  core main.
  * `orders_item.dart` imports `package:flutter/material.dart` again. The
    Remixicon move (1.29.1) commented it out by mistake, so `OrdersItem`
    was not a widget.
  * The manager swipe-button labels and the POS customer picker's
    "no name" fallback use wire keys from the new `ManagerOrderKeys`, and
    the checkout's "Payment" heading uses `OrderCheckKeys`. Raw base_sdk
    has no `TrKeys.swipeTo*`, `TrKeys.noName` or `TrKeys.payment`. The
    wire strings are unchanged (`swipe_to_accept`, `no_name`, `payment`,
    ...) and already declared in `manifest.json`.

## 1.29.2

* fix(theme): widgets read their surface, card, stroke and ink colours from Theme.of(context) at build time (AppStyle.surfaceFor/cardFor/cardAltFor/strokeFor/subtleStrokeFor/inkFor/secondaryInkFor/faintFor) instead of the AppStyle.isDark-resolved statics, so a live dark/light switch restyles open pages instead of leaving the old mode's colours (Ray, 2026-10-04).

## 1.29.1

* fix(icons): every icon is Remixicon (`package:remixicon`, `Remix.*`), the
  fleet's one icon set. Material `Icons.*`, `CupertinoIcons.*` and
  `flutter_remix` uses are replaced with their Remixicon equivalents;
  `flutter_remix` is dropped and `remixicon: ^1.4.1` is required. Icons only.

## 1.29.0

* feat(checkout): the price breakdown shows "You saved X with your
  subscription" when the quote carries `subscription_savings` (customer
  subscription free delivery, delivery discount or service fee waiver).
  Needs base_sdk 1.82.0.

## 1.28.0

* feat(orders): Braintree as a native payment method for order and parcel
  checkout on Android and iOS. With a `braintree` gateway tag,
  `OrdersRepository.process` and `ParcelRepository.process` create the
  order as before, then pay it in Braintree's drop-in through payments_sdk's
  `payments.braintree_native_checkout` seam (payments_sdk >= 1.3.0). The
  server charges the amount on the document. On success they answer
  `native-paid://braintree`, and the checkout screens treat the order as paid
  with no WebView.
* On web or Windows, without payments_sdk, or when the drop-in cannot run,
  the existing path runs unchanged. No WebView gateway changes.
* Needs the pay PR adding `braintree_client_token` / `braintree_checkout`
  (merge pay first). Tests: `test/braintree_native_test.dart`.

## 1.27.1

* fix(orders): parcel lists send the Parcel Order status labels ("On a way")
  and page with limit/offset, so paging and the on-the-way filter work.

## 1.27.0

* feat(orders): PayPal order and parcel checkout use the wallet's PayPal
  REST Orders v2 cmds. `OrdersRepository.process` and
  `ParcelRepository.process` with PayPal call
  `api.payment.create_paypal_rest_order {target_type: order|parcel,
  target_id}` and answer its `approve_url`. `WebViewPage` sees the
  `paypal_rest_return` redirect, captures with
  `api.payment.capture_paypal_rest_order {order_id}` and treats the order as
  paid only when the capture succeeded. A parcel paid in an external
  browser is captured by the server's return endpoint.
* The hosted `api.payment.initiate_paypal_payment` and
  `initiate_paypal_parcel_payment` cmds are retired in pay in the same
  wave; merge together with that pay PR.
* Tests: `test/gateway_cmd_test.dart`, `test/paypal_rest_return_test.dart`.

## 1.26.0

* feat(orders): `ActiveOrderTracker`, an app-wide poller behind the order live
  activity (`activeOrderTrackerProvider`). Before this change only
  `OrderProgressPage` polled, so the entry started only once that screen
  was open and stopped updating when it closed. The tracker polls each
  active delivery order every 15s while it is on the way (with the driver
  location) and every 120s otherwise. It never polls in the background and
  stops at delivered, cancelled, paid or failed. It starts at app start
  (new customer `di_hooks` entry), after checkout, on resume, when the home
  glance card loads active orders, and on an `order_status` push
  (base_sdk >= 1.79.0 `PushMessages`, fed by comms_sdk >= 1.21.0).
* `OrderProgressPage` reuses the tracker instead of running its own poll. It
  reloads its view only when a poll saw a new status or driver.
* fix(orders): `getActiveOrders` asks for
  `accepted,processing,ready,on_a_way`. It asked for `accepted` alone, so
  the home glance card never showed an order that was processing, ready or
  on its way. The orders backend now resolves a comma-separated status list
  and the `on_a_way` (Shipped) and `processing` (Cooking) aliases.
* fix(orders): the live activity reads the backend's own status spellings
  (`Shipped`, `Cancelled`) and treats `Pickup` like `pickup`.
* feat(orders backend): the customer gets an `order_status` push on every
  real status transition, with the new status and the order id in `data`.
* Requires base_sdk >= 1.79.0.
* Tests: `test/active_order_tracker_test.dart`, `test/gateway_cmd_test.dart`,
  `frappe/tests/test_order_status_push.py`,
  `frappe/tests/test_list_orders_params.py`.

## 1.25.0

* feat(orders): customer order tracking live activity (design section 2).
  `OrderLiveActivity` maps the polled order and the driver location onto
  base_sdk's `LiveActivities`. The entry has five segments with a car
  tracker, and moves through Placed, Preparing, Picked up, On the way,
  Arriving now and Delivered, or Order cancelled.
* `OrderProgressPage` polls every 15s while the order is on its way. It
  keeps 120s otherwise and does not poll in the background. It also calls
  the previously unused `getDriverLocation`, silently, to move the car.
* There is no ETA field yet, so "Arrives about" shows the delivery time
  chosen at checkout.
* Pickup orders get no entry.
* Requires base_sdk >= 1.76.0 (comms_sdk >= 1.19.0 draws it).
* Tests: `test/order_live_activity_test.dart`.

## 1.24.1

* fix(manifest): install the `assets/demo/orders` fixtures from the top-level
  `installs` instead of one `app_type` block, so every compose that
  registers the `assets/demo/orders/` pubspec entry also has the directory
  behind it (flutter failed with "unable to find directory entry").

## 1.24.0

* feat(demo): demo runs the real repositories through base_sdk's
  `DemoGatewayInterceptor` (requires base_sdk >= 1.73.0). The DI hooks
  register only the real repositories and register the
  `assets/demo/orders` fixture directory; every platform cmd a demo session
  sends is answered from `templates/assets/demo/orders/<cmd>.json`, and an
  unknown cmd fails loudly with `DemoFixtureMissing`.
* Removed: `MockCartRepository`, `MockOrdersRepository`,
  `DemoSellerOrdersRepository`, and the demo-session swap code that chose
  them.

## 1.23.1

* fix(theme): surfaces, cards, ink and strokes now follow the app's light/dark
  mode instead of hardcoded light colours or static theme reads.

## 1.23.0

* feat(drivers): the shop side of Ray's own-drivers ruling — a shop may keep
  its OWN drivers instead of drawing from the platform pool for every load,
  and the roster that records them is what the load side reads.
  * **`/load/drivers`** — the roster (`ShopDriversBody`) in the standard
    list language, because it is the same shop reading the same kind of
    list one screen over from `/load`. Each row is a driver with one way
    off the roster; removing is confirmed and the confirmation says what
    stops working, since it is a decision about future loads rather than a
    tidy-up. The header states out loud what the roster DOES — a shop with
    its own drivers can only load those drivers — because that is the whole
    consequence of the button.
  * **The add flow** searches the platform driver list the issue-a-load
    picker already draws (`api.order.load.list_shop_deliverymen`), minus
    whoever is on the roster already, and one tap sends
    `api.shop_drivers.add_shop_driver`. Every write is re-read rather than
    guessed at: an add or a remove refetches the roster, so a backend
    refusal leaves the list exactly as it was.
  * **"Manage drivers" on `/load/issue`** — the picker offers what the
    roster allows, so the way to change the offer sits beside it. The body
    refetches its drivers when the roster pops, so a driver added there
    shows up in the picker without leaving the screen.
  * The three roster endpoints are ZONES' (`api.shop_drivers.*`, all scoped
    to the caller's own shop), reached through the universal gateway like
    every other call in this slice. Nothing is faked: on a tenant without
    them each call fails through `ApiResult.failure` and the roster shows
    its could-not-read line. No demo twin, for the same reason the loads
    facade has none — who a shop hires is not seeded shift data.

## 1.22.0

* feat(loads): the manager side of driver consignment LOADS, against the
  backend that merged as commerce#135
  (`frappe/src/tenant/api/order/load.py`). A load is an Order the shop
  issues to a driver: the shelf is decremented ONCE when it goes out, the
  driver sells from the van stop by stop and brings the leftovers back,
  and closing the load charges him the variance — issued minus sold minus
  returned, at the load's own unit prices — against his wallet.
  * **`/load`** — the shop's loads in the standard list language
    (`LoadsList`): the two real statuses as filter tabs, each fed by its
    own `api.order.load.get_shop_loads(status)` call so both counts are
    real and switching tabs costs no round trip. A card carries the four
    facts the shop reads a load by — the driver, when it went out, how
    many lines, and how much of what was issued is still on the van.
  * **The load detail** — the line table (issued / sold / returned /
    remaining, the unit price, and each line's variance value once the
    load is closed) plus the ONE action an open load has, Close. It is a
    pushed PANE of the section-38 list flow at plane widths and the
    bottom sheet on a phone, the same shape `/order-history` reaches an
    order detail in; no per-load route, no id through the router.
  * **Closing names the money first.** `close_load` is what debits the
    driver, so the confirm dialog states the variance amount that will be
    charged before the shop commits, and says plainly when there is
    nothing to charge. The shop may close without the driver; the backend
    is idempotent, so his own Close afterwards charges nothing twice. A
    closed load shows what it cost and offers no action.
  * **`/load/issue`** — pick the driver from
    `api.order.load.list_shop_deliverymen`, pick the shelf rows off the
    create-order flow's OWN picker (the same `orderProductsProvider` /
    `productCategoriesProvider` pair behind the same search field,
    category chips and `ProductsBody` rows the walk-in till uses — not a
    second picker), review the draft with its value at shelf prices, and
    send one `api.order.load.create_load`. Quantities are clamped to what
    the shelf holds, because issuing is what takes the goods off it. On
    success the page pops with the load and the shop lands on its detail.
  * Entry point: the orders workspace header's new loads utility, beside
    the board's bell and date chip — where the manager order screens hang
    their entries. It is drawn only when the host wired it, so a compose
    without the loads pages is unchanged.
  * `ShopLoadsRepositoryFacade` / `ShopLoadsRepository` are orders' own
    (like the seller-orders facade, not an ADR-005 seam) and reach the
    four cmds through the universal platform gateway, the same way the
    walk-in customer create reaches `api.order.create_walk_in_customer`.
    Registered by `ManagerOrdersDependencies.register`; no demo twin — a
    load is stock leaving a real shelf, so a demo build shows the empty
    list rather than inventing vans.
  * Disclosed: `_serialize_load` carries no `closed_at`, so a closed load
    read from the LIST has no closing time and the surface says nothing
    about one; the `close_load` answer does carry it, so the load the
    shop just closed shows it. Covered by `test/load_manager_test.dart`
    (draft arithmetic, variance, list filtering, the model) and
    `test/gateway_cmd_test.dart` (the four cmd names and payloads).

## 1.21.1

* fix(pos): the walk-in customer, both halves. The manager create-order
  flow's "new customer" step had NO server method behind it
  (`orders_adapters.dart` posted a dead
  `/api/method/paas.api.user.user.create_walk_in_customer` under a TODO,
  fixplan M19), and a sale with no customer entered at all had no answer
  for `Order.user`, which is a required link.
  * **No details entered -> the seller's own account is the customer**
    (Ray 2026-09-18: "in paas_pos i think if seller was making order for
    walkin customer and not input details it then used seller account as
    customer"). `resolveWalkInOrderCustomer`
    (`lib/src/manager/domain/walk_in_customer.dart`) is the rule as a pure
    function; `SellerOrdersRepository.createOrder` asks it for the
    `user_id`/`phone` it puts on the wire. A picked or just-created
    customer always wins. With neither a pick nor a cached seller profile
    the two keys stay ABSENT exactly as before — nothing invents an
    identity.
  * **Details entered -> a real server method creates the customer.**
    `PosCustomersFacade.createUser` now calls
    `api.order.create_walk_in_customer` through the platform gateway,
    served by orders' own `frappe/src/tenant/api/order/walk_in.py`:
    seller-only (`_get_seller_shop`, the same ownership rule every other
    seller endpoint uses), creating a login-less `User` (a Website User
    with no password and no welcome mail — never users' `register_user`,
    which is OTP self-signup and would mint an account for someone at a
    till), idempotent on the shop + phone via a derived `.invalid`
    identity or on a real email. It writes no `User Shop` membership, so a
    walk-in customer is not in the customer picker's later shop listing —
    `User Shop.role` is a required Link to `Role` and this fork ships no
    customer-shaped Role fixture to point it at.
  * `_is_pos_order` and the create-order contract are untouched.
  * Requires the orders backend module from this version for the create
    lane; the no-details lane is client-only. Covered by
    `test/walk_in_customer_test.dart` and
    `frappe/tests/test_create_walk_in_customer.py`.

## 1.21.0

* feat(demo): demo repositories follow the runtime demo session. base_sdk
  1.61.0's `DemoSession` adds the runtime half of the demo switch (a
  server-marked demo account signs in through the real login and the app
  serves that session from the same fixtures the tour uses; nothing on
  screen changes). This SDK's demo seams now ask that switch,
  `DemoSession.demoActive` (a demo build OR a demo session), instead of
  the compile-time `AppConstants.isDemo` alone:
  * `OrdersSdkDependencies` (orders + cart twins) and
    `ManagerOrdersDependencies` (seller-orders twin) choose the twin by
    `DemoSession.demoActive` at registration and add ONE listener each on
    `DemoSession.instance` (once, guarded) that drops and re-registers
    exactly the singletons the hook itself registered when the switch
    flips - after a demo login, before routing, and back on sign-out. A
    host's own registration of the same facade is never swapped. The
    cart.sync push handler is re-attached over the fresh cart facade. A
    flip that lands before the first `register` call is a no-op (the
    registration then reads the switch itself); nothing in the re-register
    can throw.
  * `ManagerLaunchWindowLoader` reads `DemoSession.demoActive` per call
    for its no-DI fallback, so a launcher that never composed manager DI
    follows the session too.
  * Requires base_sdk >= 1.61.0. No screen, string or tour fragment
    changes. `test/demo_session_di_test.dart` covers the three states and
    guards that no `AppConstants.isDemo` read remains in lib/ or
    templates/.

## 1.20.2

TWO TABLET DEFECTS from the 2026-09-07 tablet design audit (approved
design strip frames 33a, 33d and 38a checked against the paas_manager and
minilauncher stills at 1066 logical and the retry-leg geometry at 800).

* Order history on planes (38a, audit defect 8): the root of the pushed
  `/order-history` page had NO back affordance at two or three planes -
  `PlaneHost` only draws its corner pill once a second plane exists, and
  the installed page put `FloatingBackPill` in its compact branch alone.
  `OrderHistoryPlaneFlow` now takes an optional `onExit`; when the host
  passes one, the flow draws the bare corner Back (base_sdk's
  `FloatingBackPill`, bottom-END, 16 logical in from both edges inside
  the SafeArea - exactly where `PlaneHost` parks its own) while no detail
  is open, and it pops the route. With a detail holding the last plane
  the host's pill pops the pane instead, so there is never more than one
  back per screen (the 12:36Z two-state rule: "back with no other buttons
  sit at the corner"; 38a: "back is the one corner pill"). The installed
  `order_history.dart` passes `Navigator.maybePop`, the same fallback the
  phone's pill already uses. To own the open-detail state the flow now
  builds on base_sdk's `ListPlaneFlow` directly (the same shape
  `ListDetailFlow` wraps; no new base_sdk requirement). Phone branch
  unchanged. `test/order_history_plane_flow_test.dart` covers the root
  pill, its corner, and the one-pill rule at 1280 / 1066 / 800.
* Orders board (33a, audit defect 7 - "shows 4 of 7 columns at 1066"):
  NO layout change. The approved 33a frame reads "Columns keep the POS's
  235-wide size and scroll SIDEWAYS (Delivered/Cancelled continue past
  the right edge - the bar at the bottom); more space = more detail,
  never seven squeezed columns", and its own render shows five columns at
  1280 logical with the last two past the edge; 33d keeps the same
  columns when the board yields ("the scrollbar carries the overflow").
  The 1066 still is that rule at a narrower width (925 logical of board
  behind the start rail = four 235 columns; seven would be 122 each, the
  squeezed layout the frame rules out; 800 gives 87). All seven columns
  are on the board and reached by the scroll; the new
  `test/orders_board_columns_test.dart` pins that at 1066 and 800: every
  `BoardRules.columnsFor()` status present in order at the approved
  width, the last one past the edge and reachable by the sideways drag.
* Board card clock row (`OrderClockRow`): the start-now range now takes
  the space the elapsed figure leaves, end-aligned, and ellipsises at one
  line like every other card row (33d/43a: names ellipsise at one line)
  instead of overflowing a narrow card - a yielded board column or a
  wide-glyph font. Identical when it fits; found by the new board test,
  whose test font is wider than Inter at the approved 235.
* manifest.json 1.20.1 -> 1.20.2.

## 1.20.1

* fix(tour): the `order_queue` caption in `templates/tour/orders.tour.yaml`
  wrapped to nine rows on the phone caption canvas, two more than the box
  holds, so the assembler aborted the phone video build on the
  paas_manager guided tour (run 34055429459: `caption for step
  'order_queue': 9 rows overrun the caption box by 105px (it holds 7)`)
  and the commit-back then dropped the shell's Play listing assets
  (feature graphic, icon, phone chapter videos, wide reel) from main. The
  caption now wraps to five rows at the assembler's geometry (DejaVu Sans
  Bold 64 px, 936 px wrap width, 84 px row pitch, a 7-row box) with the
  same meaning: one queue for every order state, and the launcher counting
  what is waiting on you with no takings figure. The second `*...*` phrase
  is gone as well - only the first marked phrase is ever highlighted.
  Before and after:

  ```text
  New, accepted, ready, on the way - *every order* moves through one queue the moment it lands. On the launcher, the manager window counts what is *waiting on you* and keeps the takings inside the app.
  New, accepted, ready, on the way - *every order* in one queue. The launcher counts what is waiting on you, never the takings.
  ```

  No screen changes. Shells pick the fragment up on their next tour run:
  the composer refreshes the cache copy and captions only reach
  `tour.resolved.json`, never a committed shell file. `order_history`
  (five rows) already fits.
* manifest.json 1.20.0 -> 1.20.1 so version-aware cache reconciliation
  re-merges the fragment into every shell.

## 1.20.0

THE MANAGER WINDOW ON THE LAUNCHER CANVAS - approved design strip frames
53f and 53l (Ray 2026-09-01, "all launcher screens approved"): manager
mode, the same screen and the same binary as driver mode, and the takings
figure deliberately absent.

* New `ManagerLaunchWindow` (`lib/src/manager/presentation/launcher/
  manager_launch_window.dart`), the content of the launcher's manager
  window (chip 1256): "Orders to accept", the "Waiting on you" count of
  orders in the `new` column, and one Open orders action that opens the
  manager app. The launcher owns the chrome and the placement (53g); only
  the ranking and the payload differ from 53e (chip 1258).
* NO TAKINGS (chip 1289): Ray ruled earnings and balance off the canvas on
  53e; sales figures are money by the same reasoning, so today's takings
  are omitted here as the frame's labelled extension of that ruling -
  `ManagerLaunchQueue` carries a count and no amount, and nothing in the
  window formats a currency. One word reverses it.
* DATALESS BACK SEAT (chip 1288, ruled: "data dont show on launcher when
  another mode is active"): `ManagerLaunchWindow.dataless` renders the Open
  orders affordance alone, so the window is useful and tappable without
  data. On 53l, where only the manager app is installed, the launcher
  derives one mode and draws no driver row at all (chip 1284) - that is the
  launcher's derivation (53k), nothing here decides it.
* Data comes through the same facade the manager order board reads
  (`SellerOrdersRepositoryFacade.getOrders(status: open)`: the statistic's
  `new_orders_count`, else the page's length), which in an IS_DEMO build is
  the seeded `DemoSellerOrdersRepository`; a composition with no facade and
  no demo seed, or a backend that does not answer, draws the headline and
  the action without a count and never throws.
* manifest.json 1.19.1 -> 1.20.0: top-level `integrations` inject the
  window under launch_sdk's `// @launcher-windows` marker and its import
  under `// @launcher-windows-imports` (productivity_sdk's glance pattern;
  requires launch_sdk >= 1.4.3, declared in `_comment_requires`); top-level
  `tr_keys` for the window's copy (`orders_to_accept`, `waiting_on_you`,
  `open_orders`) and the back-seat title (`manager`). The mode line and
  the "set from the app found" status (chip 1257) are the launcher's
  (53k); nothing here names a package.
* Tests: `test/manager_launch_window_test.dart` covers the populated,
  count-less and dataless states, the no-currency exclusion, the loader
  against the demo seed and against a facade that fails, and the manifest
  wiring.

## 1.19.1

* Fix: drop `const` on Manager shipping/select-address route constructions
  that became non-const in 1.19.0 (compile break in every shell installing
  orders_sdk manager pages).

## 1.19.0

* WALK-IN ORDER FLOW ON PLANES — approved design strip section 37, frames
  37a–37e (Ray 2026-08-30 12:23Z "build authorized"; decision (a) locked:
  /order dissolves into the cart pane at plane widths). The shipped
  create-order chain (commerce#79: /order-products → /order →
  /shipping-address → /select-address → /delivery-time) is re-laid in the
  plane language on the SAME providers — composition only, no data change.
  * New `src/manager/presentation/walk_in/walk_in_plane_flow.dart`:
    `WalkInPlaneFlow`, the PlaneHost stack of the cascade — the orders
    board as the yielded origin (`PlaneSpan.all`), the walk-in page
    claiming TWO (products | cart; yielded to one plane at the fold it
    compresses to its products column, the cart one Back away), the
    product-details pane (the 12:02Z sheet fork: FoodDetailsModal is a
    sheet on the phone, a pane at plane widths), /shipping-address and
    /delivery-time as DEFAULT one-plane steps in the LAST plane, and
    /select-address claiming ALL with `allowNeighbors: false` (the 19b/20b
    map ruling). The host's corner Back pill (347, bottom-END) pops the
    NEWEST step; at the root it exits the route and the board re-expands.
  * New `src/manager/presentation/walk_in/walk_in_board_rail.dart`:
    `WalkInBoardRail` (chip 675) — the ALL-declaring board compressed to a
    one-plane rail: colour-coded column heads with the board's own count
    pills over two-line mini cards (number + total, customer + payment),
    read from the queue providers the workspace already fetched. Empty
    columns are not drawn.
  * `templates/pages/manager/create_order/create_order_page.dart` is the
    host shell: two or more planes (`PlaneHost.planeCountFor`, the
    BoardLayoutSwitch rule) build the flow with the `${package}` step
    widgets; one plane is the shipped compact page (37d) with the shipped
    pop | Ordering FAB pair re-housed per the two-state rule — "Ordering ·
    total" (690) at the START pushing /order, the corner Back pill (347)
    at the END. The old `AdaptiveShell` + hard-coded `SplitPane` are gone:
    products | cart is now produced by the declaration. Header: the
    171-pattern bare title ("Walk-in order"); canonical 318 search field
    (with the filter suffix) + 349 category chips over the shipped
    OrderFoodItem rows (678/679/680).
  * `order/widgets/order_pane.dart` (681): grows `onNext` (the plane push;
    null keeps the route push) and the calculated subtotal row (684,
    "Subtotal · N items" — getCalculate already runs there; totals stay on
    /delivery-time). `order/order_page.dart` (phone only, 37d's push
    chain): Next at the START, corner Back pill at the END.
  * `shipping/shipping_address_page.dart` (686–689): grows `onNext` /
    `onSelectAddress` — hosted in planes they push into the planes and
    Next docks at the pane's foot under the "Shipping" title; on the phone
    route Next at the START, corner pill at the END. The /select-user,
    /select-section, /select-table pickers stay pushed routes (list-picker
    family, group J — not framed in 37).
  * `shipping/address/select_address_page.dart` (691–695): grows
    `onClose`; Confirm location writes the pick into 689's field and pops
    the plane (centred on its own when hosted — the host's pill holds the
    END corner) or the route (Confirm at the START, pill at the END).
  * `shipping/details/delivery_time_page.dart` (696–699): "Place order"
    title, the button becomes "Place order · total" with the offline-queue
    line under it (the shipped orderQueued path told in one line: the
    order queues on this device and syncs); hosted it docks under the
    cards, on the phone it sits at the START with the corner pill at the
    END. popUntilRoot still ends the flow under either width.
  * Surfaces of the five pages move to `AppStyle.surfaceDark` with
    `textPrimary` ink (the tokens every plane-hosted sibling uses); the
    shipped row and card widgets (OrderFoodItem, FoodStockItem, the
    delivery-type / payment cards) keep their shipped dress — their dark
    redress belongs to the dark-mode fleet wave, not to this layout.
  * Manifest (app_type.manager.tr_keys): `walkInOrder`,
    `searchWalkInProducts`, `orderItems`, `shipping`, `placeOrder`,
    `offlineOrderQueuesAndSyncs`. No new base_sdk requirement — the
    1.43.0 plane model 1.11.0 already requires.
  * Test: `walk_in_plane_flow_test.dart` — 1280 (rail | products | cart;
    details pane in the last plane; shipping in the last plane with the
    board off stage; the map ALL and alone; the pill popping one step at
    a time down to the route exit), 800 (the two-plane claim fills the
    fold, no rail; shipping compresses the walk-in to its products column)
    and 393 (the newest step is the whole screen).

## 1.18.3

* fix(demo): `MockOrdersRepository`'s seeded customer order trades in rand
  (Ray 2026-09-04 13:13Z "in fact you should go check all tour of the app
  shells"). Its `CurrencyModel` was the one USD/`$` left in the fixtures
  (id `1`, symbol `$`, title `USD`) while `DemoSellerOrdersRepository` and
  the rest of the demo seed are ZAR; it is now id `ZAR`, symbol `R`, title
  `South African Rand`. Total (45.00), status, shop and lines unchanged.
  Pairs with merchants_sdk 1.28.2, which seeds the same rand into
  LocalStorage for the manager till.

## 1.18.2

* fix(demo): demo order numbers stop announcing themselves as demo (Ray
  2026-09-03 21:45Z "demo in text or demo data is not needed").
  `DemoSellerOrdersRepository`'s seven seeded orders drop the `DEMO-`
  prefix (`DEMO-1041` … `DEMO-1035` -> `1041` … `1035`) and orders the
  POS creates in-session follow (`DEMO-${_nextId++}` -> `${_nextId++}`,
  still counting from 1042), so the board card, the collect sheet and the
  history list print "№1041" instead of "№DEMO-1041". kitchen_sdk 1.4.1
  makes the identical change to its tickets so the two fixtures stay in
  sync. Customers, lines, prices, statuses, times and counts are
  unchanged.
* fix(demo): the customer-side `MockCartRepository`'s group cart renames
  "Demo Cart" -> "Thandi Mokoena" (the first seeded customer), which is
  what the order screen's cart list prints; id, uuid and lines unchanged.

## 1.18.1

* fix: drop const on AppStyle.primary (getter since core #105) in six
  order-history/status widgets so composed shells compile.
  `order_status.dart:133,150,168` and `promo_code.dart:130` lose the `const`
  on `BoxDecoration(color: AppStyle.primary)`, `rating_page.dart:116` on
  `Icon(..., color: AppStyle.primary)`, and `OrderStatusItem.bgColor`
  (`order_status_item.dart:28`) becomes nullable with `?? AppStyle.primary`
  at the use site, since a const constructor's default value must be a
  constant. Behaviour unchanged; the customer order screens these widgets
  sit on were first wired into composed apps as routes in 1.16.0, which is
  when the invalid-constant errors started breaking paas_customer /
  supacharge composes.

## 1.18.0

* ORDER HISTORY's plane flow moves into the package (approved frames 38a +
  38d, Ray 2026-08-30 12:23Z; the bare trailing plane is the 10:47Z rule
  frame 38b draws for the sibling notifications list). The behaviour
  itself shipped in 1.12.0 — the fleet review of the tablet store stills
  (2026-09-02, still 13-order_history) read the installed page as "adaptive
  columns, no PlaneHost"; on main it has been `ListDetailFlow` since
  2026-08-31 (commerce #92), and the still's two full-width columns with
  no detail are exactly the list holding both planes of the 800-logical
  fold with nothing tapped. What was missing was a test of that at each
  width, which the installed template (excluded from analysis, `${package}`
  imports) could not carry.
  * New `src/manager/presentation/history/order_history_plane_flow.dart`:
    `OrderHistoryPlaneFlow` (the `ListDetailFlow<HistoryDetail>` wiring —
    the list declares TWO, a tapped order's details push into the LAST
    plane with the default one-plane claim, the corner back pill pops the
    pane) and `OrderHistoryDetailPane` (the pane-local navigator whose
    sentinel folds the plane when the detail pops), both lifted verbatim
    from the installed `order_history.dart`, which is now the host shell
    only: it hands the shipped `OrderDetailsModal` to the pane and keeps
    the 38d phone branch (one column, bottom sheet) unchanged.
  * Test: `order_history_plane_flow_test.dart` — 1280 (list over planes
    1–2 in two columns, the third plane BARE, tap → detail in plane 3,
    pill pops, spread restored), 800 (list fills the fold, tap → list
    compresses to one column beside the detail, second tap swaps the pane,
    back restores) and 393 (the host's `AdaptiveShell` picks the compact
    branch: one column, the tap handed to the sheet, no plane flow).

## 1.17.1

* `pubspec.yaml`: `flutter_slidable` pin `^3.1.0` -> `^4.0.3`. The two
  manager-only templates (`templates/components/manager/food_stock_item.dart`,
  `templates/pages/manager/create_order/order/widgets/order_pane.dart`) are the
  only importers; paas_manager's host pubspec pins `^4.0.3` because 3.x cannot
  build on Flutter >= 3.38, so the disjoint ranges made every manager lane that
  re-extracted orders_sdk >= 1.16.0 fail version solving ("manager depends on
  flutter_slidable ^4.0.3 ... version solving failed"). The templates use only
  API unchanged in 4.x (`Slidable`, `ActionPane`, `ScrollMotion`,
  `SlidableAction`, `Slidable.of`, `SlidableAutoCloseBehavior`). Driver and
  customer hosts are unaffected (`lib/` never imports it).

## 1.17.0

* Tablet fixes 2026-09-02 (manager tablet review against the approved
  renders). `BoardLayoutSwitch`
  (`lib/src/manager/presentation/board/board_layout_switch.dart`): the manager
  orders workspace's installed `orders_home_page.dart` template now shows the
  board (approved frame 33a) when `PlaneHost.planeCountFor(maxWidth) >= 2`,
  measured from the page's own constraints, instead of `AdaptiveShell`'s
  840 px expanded window class - the plane model already grants an 800 px
  tablet two planes, so the board follows it. Test:
  `board_layout_switch_test.dart`.

## 1.16.1

* Demo seed data (`--dart-define=IS_DEMO=true`), `MockOrdersRepository`: the
  active-order card's shop is "Nonna's Pizzeria" (matching merchants_sdk's
  demo shops) rather than "Demo Pizza Shop", and its logo is base_sdk's
  inline `DemoImages` rather than a public placeholder host - the customer
  home's active-order strip captured that logo as a broken-image glyph.

## 1.16.0

* Fix-wave 2026-09-02 (Dart SDK audit, groups G4/G6/G3/G1). Every call that
  still hit a dead per-method `/api/method/paas.api...` URL or a Laravel-era
  `/api/v1/...` path now goes through the universal gateway
  (`POST /api/v1/method/rokct.platform.api`, `{cmd, payload}`) with the cmd
  the owning module's frappe manifest whitelists:
  * customer `CartRepository.insertCartWithGroup` ->
    `api.cart.insert_cart_with_group {cart}`; `OrdersRepository.process` ->
    `api.payment.initiate_{flutterwave|paypal|paystack}_payment {order_id}`
    (any other gateway name is refused client-side with a 400-shaped failure
    instead of a router 404 - the wallet half has no `initiate_*` for it);
    refunds -> `api.user.create_order_refund {order, cause}` /
    `api.user.get_user_order_refunds {page}`; repeating orders ->
    `api.repeating_order.{create,pause,resume,delete}_repeating_order`
    (`createAutoOrder` always sends the required `cron_pattern`, defaulting
    to daily); `ParcelRepository.process` ->
    `api.payment.initiate_<provider>_parcel_payment {order_id}` and
    `createTransaction` -> `api.payment.create_order_transaction`.
  * manager `SellerOrdersRepository` -> `api.seller_order.get_seller_orders`
    / `get_seller_order_details` / `update_seller_order_status`,
    `createTransaction` -> `api.payment.create_order_transaction`, and
    `getCalculate` -> `api.product.order_products_calculate {products: [...]}`
    (a JSON list replaces the bracket-style query). `PosProductsRepository`
    -> `api.seller_product.get_seller_products` / `get_seller_categories` /
    `get_product_details {product_name}` with `limit_start` paging.
  * `OrderCreateSyncHandler` (the POS offline outbox) replays the payment
    transaction through the same gateway cmd, keeping the
    `X-Idempotency-Key` header via `PlatformGateway.call(options:)`.
  * `templates/adapters/manager/orders_adapters.dart`: the section/table
    pickers send `limit_start`/`limit_page_length` (the server takes no
    `page`, `search` or `shop_section_id`).
* Customer routes recovered (fix-wave route map): `app_type.customer` now
  declares `/order`, `/orderScreen`, `/order_progress`, `/parcel_page`,
  `/info_screen`, `/parcel_list_page`, `/parcel_progress_page` with shells in
  `templates/routes/orders_customer_route_pages.dart`, and fills base_sdk's
  `pushOrdersListRoute` / `replaceOrdersListRoute` / `pushOrderRoute` /
  `pushOrderProgressRoute` / `pushParcelRoute` / `pushInfoRoute` /
  `replaceInfoRoute` / `pushParcelListRoute` / `replaceParcelListRoute` /
  `pushParcelProgressRoute` seams. Before this every one of those calls hit
  the host's `noSuchMethod` StateError.
* `flutter_slidable: ^3.1.0` added to pubspec (two manager templates import
  it; pinned from the pre-fork POS pubspec).
* FLAGGED, not built (no server method - owner decision needed):
  `CartRepository.startGroupOrder`, and the walk-in customer create in
  `orders_adapters.dart`. Both keep failing visibly on their dead path with
  a `TODO(fix-wave 2026-09-02)` at the site. `ParcelRepository.createTransaction`
  is routed but wallet's `create_order_transaction` only resolves Order
  docnames today (parcels are refused server-side).
* Tests: `test/gateway_cmd_test.dart` (cmd + payload per rewritten call,
  over a recording HttpService; no socket) and
  `test/manifest_wiring_test.dart` (routes <-> shells <-> seams).

## 1.15.0

* `DemoSellerOrdersRepository` — demo data behind the manager's two order
  screens. `ManagerOrdersDependencies.register` now selects it over
  `SellerOrdersRepository` under `--dart-define=IS_DEMO=true`, the same
  `AppConstants.isDemo` ternary merchants_sdk's POS seams and products_sdk's
  catalog facades already use. Nothing about the production path changed.
  * WHY: the guided tour runs the app in demo with zero backend calls, so
    the `order_queue` and `order_history` stills were capturing empty
    states — a brand-new shop's truth, but not a marketing screenshot.
  * WHAT IT SERVES: a seeded shift of seven fictional orders across
    new / accepted / ready / delivered, with plausible rand totals and
    times that walk backwards through the trading day. Counts for every
    board column are computed off the live overlay, so the pills agree with
    the rows actually served. History is the delivered + canceled pair.
  * WRITES are acknowledged in memory: a status move, a collect-in-person
    conversion or a POS sale sticks for the rest of the session and resets
    on the next launch (zones_sdk `DemoDriverDeliveryZonesRepository`
    overlay convention). No HTTP client is ever constructed and nothing
    leaves the device.
  * The seeded dishes deliberately match products_sdk's and kitchen_sdk's
    demo menus, so the queue, the menu and the kitchen tell one story.
    Duplicated rather than shared — ADR-005 keeps these SDKs free of
    cross-SDK imports, and a handful of dish names is cheaper than a seam.
* Tour fragment: the demo-grounding note now records that both steps are
  demo-backed. `PosProductsRepositoryFacade` is still un-gated, so the POS
  create-order flow stays deliberately un-toured.

## 1.14.0

* Saved-card payments name the CARD, not a credential. `Saved Card.token`
  is the gateway reuse credential — presenting it to the gateway charges
  that card again — and pay confined it to a Frappe `Password` field
  (pay#46), so it stopped travelling to clients at all. Every saved-card
  path in this SDK now follows the handle:
  * REPEATING / AUTO ORDERS — the one that actually broke.
    `process_repeating_orders` in `orders/frappe/src/tenant/tasks.py`
    fetched the Saved Card and passed `card.token`. Under a `Password`
    column that reads back as a row of asterisks, which resolves to no
    card, so the charge was REFUSED before any gateway call: repeating
    orders quietly stopped paying. It now passes
    `saved_card=ro.saved_card` — the docname the Repeating Order already
    stores — and the `frappe.get_doc` that existed only to reach the
    credential is gone. `promotions/frappe/src/tenant/tasks.py` is a
    byte-identical composed copy and carries the same change.
  * `order_check.dart` passes `_selectedCard!.id` — the Saved Card
    docname — to `processTokenPayment`, where it passed
    `_selectedCard!.token`.
  * `auto_order_notifier.dart` needed NO change: its `savedCardId`
    already IS the docname (the picker's value is `card.id`), which the
    old API refused and the new one accepts. It is now commented so the
    next reader does not "fix" it back.
* Tests: `orders/frappe/tests/test_repeating_order_saved_card_charge.py`
  and the identical suite under `promotions/frappe/tests/` (8 tests
  each; 3 of the 8 fail against the pre-change task). The headline test
  is end to end — a due repeat order on a saved card is created, charged
  once against the docname, and produces no payment-failed notification
  — with guards for an unknown card, another user's card, the
  ringfenced-wallet path, and a saved-card method with no card. The
  bench script `tests/verify_auto_order_flow.py` took
  `tokenize_card(...)["token"]`, which can now only KeyError; it takes
  `["name"]` and tops up with `saved_card=`. No real credential value
  appears in any test, fixture or message.
* REQUIRES base_sdk >= 1.50.0 and a backend carrying pay#46. Against an
  older backend a saved-card charge is REFUSED without being made — the
  failure mode is a payment that does not happen, never a wrong one.
* VERSIONING NOTE: the `order_check.dart` half shipped in commerce#92
  with no orders_sdk bump (that PR was deliberately held to two files),
  so it went out under 1.13.0. This entry covers it as well as the
  backend half landed here.

## 1.13.0

* DELIVERY COLLECTED IN PERSON (approved design strip section 43, frames
  43a tablet / 43b the confirm guard / 43c phone / 43d the card states /
  43e offline). The customer turns up at the counter for an order she
  placed for delivery. Ray's policy, unbent: the goods are NEVER
  withheld and never forfeited — what changes is only where the delivery
  fee ends up.
  * A new **collected-in-person** block the manager order detail mounts
    directly under its price block, and which renders NOTHING unless the
    order is a delivery order still waiting to be handed over: the
    deliveryman row (**811** dashed and faint when nobody has been
    dispatched, **812** solid and cyan with an `ON A CALLOUT` tag when
    somebody has — this row is what decides the branch), the single
    primary action lane **813** ("Customer is here — convert to pickup",
    one verb, a bag glyph and never a truck), the outcome named BEFORE
    the tap (**814** green "the fee goes back to the customer's wallet" /
    **815** amber "the fee is kept — it covers his callout"; ONE
    component with two tints, never both on screen), and Ray's till line
    **816** verbatim.
  * The confirm guard **817**/**818**/**819** (the chip-768 pattern —
    the consequence before the tap, never a snackbar after it): four
    ledger rows, one per thing that actually moves — Goods, Delivery
    type, Delivery fee, Driver task — so the two branches can never be
    confused. The affirmative button is deliberately the WIDER one:
    handing the goods over is never the risky choice.
  * The delivery-type chip **810** lifted out of the board card into the
    detail, and the two converted board-card states **820**/**821**: the
    struck fee and the dropped total are the visible proof of the
    conversion's money write, so fee-returned versus fee-kept is legible
    from the card alone without opening the order. `get_seller_orders`
    now serves `delivery_type` and `delivery_fee` (it did not, so the
    board card's type chip had nothing to render) plus the two new
    conversion fields.
  * OFFLINE (43e) the lane stays **enabled** and is relabelled in place —
    "Hand over now — convert when back online" — because refusing to give
    the customer her goods is the one thing that must never happen. The
    branch is undecidable offline (driver assignment and wallet balance
    are both server state), so 814/815 are replaced by a neutral note and
    the conversion is queued through a new `order.collect_in_person` sync
    handler. The endpoint is idempotent, so the replay converts nothing
    twice; a backend refusal parks in Sync issues rather than silently
    reverting a hand-over that already happened.
  * ONE call, never a client-orchestrated sequence:
    `SellerOrdersRepositoryFacade.convertDeliveryToCollected` hits the one
    new atomic seller endpoint (merchants `convert_delivery_to_collected`,
    merchants_sdk 1.20.0). The settlement ordering that keeps the driver
    from being paid the delivery fee twice lives inside that one
    transaction, where a dropped connection cannot get between the two
    writes.
  * Pickup now reads as a BAG on the board card's type chip (it read as a
    walker), so a converted card and the action that made it are
    recognisably the same thing.

## 1.12.0

* ORDER HISTORY adopts the standard list language (approved design strip
  frames 38a + 38d, Ray 2026-08-30 12:23Z: "33 list language = STANDARD
  for all lists"). The shipped page was an undesigned white `ListView`
  with two floating buttons (a `PopButton` bottom-start and an equalizer
  filter FAB bottom-centre).
  * New `src/manager/presentation/history/order_history_list.dart`: the
    list body in the 33 dress — the header count pill carrying the
    shipped "There are N orders" line (chip 700), the shipped
    `FilterScreen` date range re-homed from the FAB to a header utility
    (chip 358), history's real statuses as the 362/363 tab bar, the
    board's own order card carried to a FINISHED order (chips 352/353/354
    — progress chip full at 100%, clock FROZEN at `updatedAt` so the card
    reads how long the order took), and "View more · +N" (chip 356).
  * THE STATUSES, disclosed: the shipped `fetchHistoryOrders` call asks
    `get_seller_orders` for `delivered` only — the `statuses[]` filter is
    a recorded endpoint gap, so one call cannot fill both tabs. The
    Delivered / Cancelled tabs are therefore fed by the board's own
    per-status queues (`deliveredOrdersProvider` /
    `canceledOrdersProvider`), which already page and count each status
    against the same endpoint. Real counts, real paging, no new endpoint.
  * The installed `order_history.dart` is now the host shell only: at
    plane widths the list declares TWO planes and a tapped order's
    details push into the LAST plane as a PANE (the 12:02Z sheet fork),
    with the corner back pill at the bottom-END (chip 347); on one plane
    it is the same shape with the shipped `OrderDetailsModal` bottom
    sheet, unchanged (frame 38d).
  * RECEIPT REPRINT in the order detail — Ray's amendment on approving
    38a ("wired to the till receipt path"). New narrow seam
    `src/manager/domain/interface/order_receipt.dart`
    (`OrderReceiptFacade` + `resolveOrderReceiptFacade()`), because
    orders_sdk must not import the SDK that owns the printer (ADR-005);
    the manager host binds it to merchants_sdk's `PosReceiptPrinter` via
    the new `ManagerOrderReceiptAdapter` in the installed
    `orders_adapters.dart`. No printer wired means no button — the detail
    never offers an action that cannot work.
  * Requires base_sdk >= 1.46.0 (the list language).
  * Test: `order_history_list_test.dart` — the two independently counted
    and independently paged status tabs, the 700 pill as their sum, the
    finished card at 100% with its frozen clock, and View-more paging the
    ACTIVE tab only.
## 1.11.0

* Manager orders board upgraded to the APPROVED design (Ray 2026-08-29:
  12:10Z "31b adopt 31a but uses our base theme"; 13:06Z "33a is
  approved"; 13:53Z "approved: 34a , 33d,33b"). The board machinery moved
  from the excluded templates/ into analyzable, tested package code at
  `lib/src/manager/presentation/board/`:
  * SEVEN colour-coded columns — New / Accepted / **Cooking** / Ready /
    On the way / Delivered / Cancelled — with coloured count pills,
    per-column refresh and "View more · +N" paging; far columns scroll
    sideways (POS 235-wide columns kept). New `BoardStatus` axis maps to
    base_sdk's `OrderStatus` where one exists; `cooking` (absent from the
    shared enum) rides the new `rawStatus` seam on
    `SellerOrdersRepositoryFacade.getOrders`/`updateOrderStatus`, with a
    new cooking queue provider and `cooking_orders_count` statistic
    parsing (falls back to the loaded length until the backend sends it).
  * Cards carry the full POS feature set in the dark base theme: 1s-ticking
    elapsed clock + time range **frozen once the order reaches Ready**
    (`OrderClock`), order-type chip with per-status progress fill
    (0/20/40/60/80/100%) and type glyph, map-pin affordance on delivery
    cards (`BoardMapDialog`), POS drag treatment (tilt/shadow/brand
    border on lift).
  * SMART SKIP (POS board_view.dart:266-273): a pickup dragged onto
    On the way lands in Delivered — with the approved airborne treatment
    (On the way dims, Delivered lights a "drop here" slot, hint banner).
  * Header: board/list toggle, date-range filter (threads from/to through
    every queue notifier into `get_seller_orders`), and the new-order
    sound bell with activity dot. The POS played a bundled wav via
    audioplayers; the fleet carries no audio dependency, so the chime uses
    the engine's `SystemSound` (no package, no asset).
  * Waiter rule carried over: a waiter login hides the On-the-way column
    (and tab).
  * Phones get the POS's LIST MODE per approved 33b: colour-coded status
    tab row with counts over a single card list.
  * 33d click behaviour: on wide windows the workspace is hosted in
    base_sdk 1.43.0's plane model (`OrdersBoardPlaneFlow`): the board
    declares `PlaneSpan.all`; tapping a card pushes the order detail with
    the DEFAULT one-plane claim into the LAST plane, the board yields and
    compresses, and the nav folds to the corner `FloatingBackPill`. On
    phones the detail stays the modal bottom sheet — the plane model's
    own one-plane degradation. The detail plane hosts the existing
    `OrderDetailsModal` in a pane-local navigator so its post-action
    `Navigator.pop` folds the plane, never the workspace.
  * The legacy four-icon-tab phone layout is retired from
    OrdersHomePage; the old per-status body widgets remain installed but
    unused (removal deferred).

## 1.10.0

* POS till sales feed the EXISTING seller create-order pipeline,
  offline-first (Ray's rulings 2026-08-28, approved strip 11g–11i). New
  `PosSaleQueue` (`infrastructure/services/pos_sale_queue.dart`): the
  finished sale is written to the local drift store FIRST
  (`ManagerOrdersLocalStore.putPending`) and enqueued as the same
  `order.create` outbox op `OrderCreateSyncHandler` already drains —
  checkout never blocks on the network; the backend's `@idempotent` +
  `offline_uuid` dedupe (the till's stable POS order id) makes retries
  safe. The body is the canonical backend `create_order(order_data)`
  contract (`shop`/`user`/`order_items[].product`) carrying the POS
  additions: the sale's REAL `status` (an in-store sale is 'delivered';
  a packed send-for-delivery sale is 'ready' and an offline one HOLDS
  there until the sync drains it) and the credit / partly-paid pair
  (`payment_status: 'Credit'` + `paid_now`). `PosSaleQueue.pendingCount`
  backs the billing page's pending-sync indicator.
* `ManagerOrdersLocalStore.toOrderData` no longer hardcodes queue rows to
  'new': the row carries the ACTUAL status the stored create body holds
  (legacy bodies without one keep 'new').

## 1.8.0

* 18+ (adults only) checkout support. `get_calculate` now answers the
  additive `contains_adult_items` / `requires_birth_date` flags (parsed by
  base_sdk's `GetCalculateModel`), and the order sheet's `_createOrder` gains
  an age gate mirroring the phone-gate precedent: when the cart holds an
  adult item and the profile has no birth date, a date-of-birth bottom sheet
  (`AgeVerifyModal`) collects it, writes it through the universal platform
  gateway (`api.user.update_user_profile`, `birth_date` "YYYY-MM-DD"), then
  re-runs calculate + order creation. The backend `create_order` failure
  markers `AGE_VERIFICATION_REQUIRED` and `UNDERAGE_PURCHASE_BLOCKED` are
  mapped in the customer orders repository onto distinct friendly,
  translatable messages (wire-key strings, declared in the manifest's
  customer tr_keys). Manager POS orders are exempt server-side (face-to-face
  ID check), so the POS flow is untouched.

## 1.7.1

* Routed the broken direct `/api/method/paas.api.*` call sites through
  base_sdk's universal platform gateway (`PlatformGateway`, fleet rule
  2026-08-15): cart (`api.cart.*` — get/add/remove/change_status/delete_cart/
  delete_user/get_cart_in_group), customer orders (`api.order.*` —
  create/list/details/review/cancel/get_calculate), coupon
  (`api.coupon.check_coupon`), parcel (`api.parcel.*` — review/types/
  calculate_price/create/list/single), seller POS create-order + offline sync
  handler (`api.order.create_order`, idempotency header preserved), seller
  shop payments (`api.seller_transactions.get_seller_shop_payments`), and the
  manager POS adapters (`api.seller_operations.get_seller_sections`/
  `get_seller_tables`, keys registered in merchants/frappe/manifest.json).
  Fixed payload keys that never matched the backend kwargs: check_coupon
  `code`/`shop_id`, get_calculate `coupon_code`, tip_process `tip_amount`,
  get_driver_location `driver_id`, add_parcel_review `parcel_id`/`review`,
  calculate_price nested `address_from`/`address_to`. Alias-only paths
  (`paas.api.repeating_order.*`, `paas.api.user.*`,
  `paas.api.payment.create_order_transaction`) and recorded endpoint gaps
  are untouched.

## 1.6.2

* Freezed 3 follow-through for the pockets PR #28 missed: `OrdersBoardState`,
  `CanceledOrdersState`, and `DeliveredOrdersState` migrated to the
  `abstract class` form, and their notifiers given the direct
  `package:base_sdk/src/handlers/api_result.dart` import that brings the
  legacy `when`/`map` extensions into scope. No behavior change.

## 1.6.1

* Rewrite the last three double-segment API call paths in
  `orders_repository.dart` to their registered composed manifest aliases
  (same client-side fix direction as pay PR #9 and the 1.5.2
  `create_order_transaction` rewrite):
  `paas.api.payment.payment.initiate_<gateway>_payment` →
  `paas.api.payment.initiate_<gateway>_payment` (pay wallet manifest
  registers the flutterwave/paypal/paystack initiate aliases), and
  `paas.api.user.user.create_order_refund` /
  `paas.api.user.user.get_user_order_refunds` → `paas.api.user.…`
  (users manifest aliases). The old double-segment paths 404 on composed
  backends. No behavior change beyond the URLs; the documented-gap
  endpoints (`get_seller_shop_payments`, templates' `search_users` /
  `create_walk_in_customer`) are intentionally untouched.

## 1.6.0

* Wide-screen (POS-style) layouts for the manager order pages, gated on
  base_sdk >= 1.11.0's adaptive primitives (`AdaptiveShell`, `SplitPane`,
  window-size classes — core PR #35 must land first). Compact/medium windows
  are byte-for-byte the old phone flows.
* Order queues: on expanded windows `orders_home_page` swaps the four-icon
  tab bar for a six-column kanban board (new / accepted / ready / on the way /
  delivered / canceled — POS's `board_view` minus its cooking column). Cards
  long-press-drag forward along the state machine using Flutter's own
  `LongPressDraggable`/`DragTarget` (no `drag_and_drop_lists` dependency, no
  host pubspec change); a drop calls the same `updateOrderStatus` repository
  call as the details modal's swipe button (new `ordersBoardProvider`), then
  refreshes the source and target columns. The four active columns reuse the
  existing per-status providers; new `deliveredOrdersProvider` /
  `canceledOrdersProvider` back the two history columns (manifest gains the
  `delivered`/`canceled` tr_keys for their headers).
* Create order: on expanded windows the product grid and the cart render
  side-by-side (`SplitPane`, POS `main_page` style). The cart body moved from
  `order_page.dart` into a shared `OrderPane` widget that both the pushed
  phone route and the embedded pane use on the same cart/payment providers;
  the embedded pane recalculates when the cart's stocks change instead of on
  route push.
* `NewOrdersNotifier` only calls `requestRefresh()` when the pull-to-refresh
  controller is attached to a scroll view — on the board no SmartRefresher
  exists and the unguarded call would throw.

## 1.5.2

* Offline POS sale payments: `OrderCreateSyncHandler._createTransaction`
  now sends an `X-Idempotency-Key` header (`<op.id>:txn` — derived from
  the same op id as the order-create call but deliberately distinct, so
  the two creates never share a key). Pairs with the pay-side
  `create_order_transaction` endpoint landing (called via its composed
  manifest alias `paas.api.payment.create_order_transaction`); the two
  call sites that used the unregistered 4-segment
  `paas.api.payment.payment.create_order_transaction` path are rewritten
  to the alias (same client-side fix direction as pay PR #9).
  The contract doc's `createTransaction` row is flipped from gap to done
  and the stale "Recorded gap" comment in `seller_orders_repository.dart`
  is updated. Best-effort semantics of the transaction call unchanged.

## 1.5.1

* Fix the manager shipping address page template (composes to
  `lib/presentation/pages/create_order/shipping/shipping_address_page.dart`):
  the six `IntlPhoneField` underline borders referenced the legacy `Style`
  class inside `const BorderSide(...)`, breaking the paas_manager APK build
  ("Not a constant expression", Build (Smart) run 31698905702). Renamed to
  base_sdk's `AppStyle.differBorderColor` and dropped `const` from the
  affected `BorderSide`s, matching the zones#16 courier de-const pattern.

## 0.0.1

* TODO: Describe initial release.
