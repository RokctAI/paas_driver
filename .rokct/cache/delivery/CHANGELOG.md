## 1.38.6

- fix: when an order, a parcel or a cash-in was made, and a driver's last visit, read on the business's own clock, two hours early before; "today" and "yesterday" are the business's days. Needs base_sdk 1.141.0, so base goes first (queue item 550). Built by Claude Duet.

## 1.38.5

- The driver's Parcel history page works while it loads: its loading cards had no height to draw in, so the page broke for that moment and sometimes stayed broken. Found by opening the app before a release (agent queue item 571). Built by Claude Duet.

## 1.38.4

- Old screens that nothing opened are gone: a delivery information page that read an address the server no longer has, the old story card, and the old cancel and log out questions the shared profile replaced. No screen a person can open changes (queue item 376). Built by Claude Duet.

## 1.38.3

- The small spinners (pressed buttons, uploads, refresh and saving lines) shimmer instead, in the colour of the text beside them (Ray 2026-12-22: "no spinners, shimmers only"). Uses `ShimmerMark` from base. Built by Claude Duet.

## 1.38.2

- Page and section loading shows shimmers in the shape of what is coming, never a spinner (queue item 375).

## 1.38.1

- Driver home, delivery, parcel and order detail sheets call `showAppSheet` instead of `AppHelpers.showAlertDialog` (deleted in base_sdk 1.125.0).

## 1.38.0

- Every driver sheet opens straight through base_sdk `showAppSheet`. The `DriverSheet.show` wrapper and `DriverSheetSurface` are deleted (the shared sheet paints the same paper). Same look.

## 1.37.0

- feat: driver sheets (DriverSheet.show) opens through base_sdk's shared app sheet (showAppSheet, app_sheet.dart) instead of showCustomModalBottomSheet / showDialog (Ray, 29 Nov: no old-style modals). Needs base_sdk 1.118.2.

## 1.36.0

- Driver orders, order history, parcels and parcel history load as card-shaped shimmers (OrdersItemSkeleton, ParcelItemSkeleton). Needs base_sdk 1.120.0.

## 1.35.1

- fix: the map app chooser shows each map app's logo in the round slot again (as the old MapsList did). Needs base_sdk >= 1.118.3 (AppSheetOption `leading`, and the drag handle drawn inside the sheet).

## 1.35.0

- feat: driver confirmations, menus and choices use base_sdk's shared app sheet, light and dark, not AlertDialogs, plain dialogs or ListTile sheets: close-load confirmation, the far-from-the-place and same-person questions, the map app chooser, and the car-photo camera / gallery / skip chooser. Keys and answers unchanged. Needs base_sdk >= 1.118.0.

## 1.34.0

- feat: Driver profile: Delete account opens the shared sheet like Sticks (what goes, hold to delete, Keep my account). Needs base_sdk 1.117.0.

## 1.33.0

- feat: the approved Juvo Driver login (Ray, APPROVED.md 27-28 Nov 2026) through auth_sdk 1.26.0's StatementEntry, light and dark. Needs auth_sdk >= 1.26.0 (Users#181).

## 1.32.9

- Tablets: parcels, order history and parcel history show their cards in two or three columns; load, sell, return and deposits keep a readable width; home and route maps marked single plane.

## 1.32.8

- Driver Orders on big tablets: three planes (list | order details | order items). OrderDetail gains optional showInfoButton; Foods title readable in dark mode.

## 1.32.7

- Driver Orders: on tablet the list and the selected order's detail show side by side (OrdersItem gains optional onOpen/selected).

## 1.32.6

- Driver app reads its own web address, DRIVER_WEB_URL (Ray 2026-11-27: each paas app has its own key; the old marketplace keys are removed).

## 1.32.5

- Juvo apps read their own web address, MARKETPLACE_WEB_URL (platform.juvo.app), instead of the empty shared WEB_URL.

## 1.32.4

- fix(render): driver_load_sell and driver_load_return are no longer bound; built without a load they draw an empty page that the render gate refuses, failing the tour (paas_driver run 44811008403).

## 1.32.3

- feat: `updateGeneralInfo` takes an optional `currentPassword` and sends it with a password change. Needs base_sdk 1.113.2.

## 1.32.2

- feat(i18n): Afrikaans copy for 195 translation keys this SDK uses and English copy for 194, so both languages are complete. No behaviour change in English except proper wording where a key was humanized.

## 1.32.1

- feat(render): templates/render/delivery.render.yaml binds 8 driver tour steps (orders, order history, parcels, parcel history, deposits, load, load sell, load return) so the render strip draws them. Home and route (live maps) and profile (drawn by the shell) are not bound.

## 1.32.0

- feat(i18n): hardcoded UI copy goes through trkeys (Ray, 2026-11-20): 3 new `delivery_*` tr_keys with bundled English and Afrikaans copy.

## 1.31.2

- fix(driver profile settings): the edit-profile sheet fills its capped height instead of sizing to the form, so the profile menu no longer shows through above it as a faded 'Profile settings' row (tour 1114c, 21-users_profile_settings).

## 1.31.1

- fix(driver home): the active-job sheet's rows fade out above the root tab pill (base_sdk `FloatingNavFold`) instead of the delivery note sitting under it; the customer name keeps one line (it wrapped as "Than / di") with the phone scaling down beside it, and the delivery address wraps to 2 lines instead of being cut (tour 1114b, 05-driver_home). The "Restauran home" label is fixed by base_sdk 1.111.1's bundled English copy for `restauran_home`.
- fix(driver history): the filter button on order and parcel history sits above the root tab pill instead of on the Profile tab; the demo history orders carry a delivery address, so the cards show it (tour 1114b, 09-driver_order_history).
- fix(copy): the orders / parcels subtitles are pluralised: "There is 1 parcel", "There are 3 parcels" (`driverCountLine`), not "There are 1 parcels".

## 1.31.0

- fix(driver home): the active-job sheet opens at its full height (two thirds of the screen), so the order's Restaurant / Home distance row and the customer-code card sit above the floating root tab pill instead of under it (tour 1114, 05-driver_home). Dragging down still collapses it.
- fix(driver route): the stop list runs to the foot of the page and fades out before the root tab pill through base_sdk's shared `FloatingNavFold` (requires base_sdk >= 1.111.0), with the pill's room as bottom padding; ending the viewport right above the pill sliced stop 3 against it (tour 1114, 08-driver_route).
- fix(driver profile settings): the avatar shows the person's photo or initials clean, with a small camera badge on its corner; the dimming overlay with a centred camera covered the initials and read as a placeholder (tour 1114, 21-users_profile_settings). The faded header above that sheet is fixed in base_sdk 1.111.0's `showCustomModalBottomSheet`.

## 1.30.8

- fix(tour): the driver_home still waits for the map. HomePage now renders an empty widget keyed `driver_home_map_ready` once GoogleMap's `onMapCreated` has fired and the map has gone idle on its first camera position; the delivery tour fragment routes to /home without a still, then polls for that key (up to 45s) and allows 4s more for tiles to fill before the screenshot. The route page has no map, so it needs no wait. Not run: tour runs only in CI; templates are not analyzable here.

## 1.30.7

- fix(driver): the home order sheet opens tall enough that its address and phone rows sit above the floating nav; the route list and its 4th stop end above the translucent pill instead of showing through it; the profile stat labels wrap to two lines ("Delivered orders"); Profile settings shows the person's avatar (photo or initials) instead of a placeholder; a demo Sell-from-load opens with one unit of the first line so the total and Confirm are live (tour 1113b).

## 1.30.6

- fix(driver): online toggle follows the settings fetch (CustomToggle synced only in initState, so demo stayed Offline); rating chip no longer clipped; job/parcel sheets collapse above the root tab pill; route header sized under SafeArea and list clears the pill; parcel screens say Parcels.

## 1.30.5

- fix(loading): page-level spinners replaced by the base_sdk shimmer `Loading()` (Ray, 2026-11-13: "Remove spinners where you can and use shimmers in the apps").

## 1.30.4

- fix(driver): income page R0.00 and empty statistics in demo. delivery and revenue both ship `api.delivery_man.get_deliveryman_order_report.json`; DemoFixtures answers from the first registered directory (delivery), whose flat copy had no `data` envelope, so revenue's income model read nothing. The delivery fixture is now the superset: `data` envelope (DriverDayReport already unwraps it) carrying the day-strip keys plus `last_order_total_price`, `last_order_income` and a dated `chart`.
- fix(driver): home showed Offline for a driver the server has online. The home reads the non-reactive `CourierStorage.getOnline()`; `fetchDriverDetails` now stores the flag before updating `driverProvider`, and the home page and bottom sheet watch `driverProvider` so they redraw with it.
- fix(driver): parcels subtitle said "There are 0 orders" above a listed parcel: `ParcelState.totalActiveOrder` was never set. It is now the fetched count.
- fix(driver): order and parcel history subtitles read "There are" with nothing after it; they now carry the count and noun like the orders page.
- Verified: flutter analyze clean on changed lib files; throwaway fixture-parse test (load + report) passed; load/parcel/demo-fixture tests pass. Templates are not analyzable here (`${package}` imports).

## 1.30.3

- chore(compliance): compliance-ignore comments with reasons for the sdk_validator --compliance findings; no behaviour change.

## 1.30.2

* fix(assets): the template marker (`templates/assets/images/marker.png`)
  is now the blue driver pin, matching paas_driver. No Dart change.

## 1.30.1

* feat(tour): the driver tour now shows every routed driver screen. New
  steps: deposits (`/driver-deposits`), my load (`/load`), sell at the
  door (`/load/sell`) and return (`/load/return`).
* feat(demo): the `api.order.load.get_my_load` fixture holds one open
  load (bread, milk, eggs) instead of an empty list, so the load screens
  have something to show in demo.

## 1.30.0

* feat(driver): driver mode turns on. The driver app now declares the
  entry the launcher looks for: an exported activity-alias
  (`.RokctDriverEntry`) of its main activity answering
  `rokct.intent.action.DRIVER` with the default category and no data. Only
  the driver compose gets it; the customer app is unchanged. The
  launcher's check (launch_sdk `DefaultHomeBridge.fleetDriverPackages`)
  found nothing before, so driver mode never appeared.

## 1.29.0

* feat(driver): the driver app lets in approved drivers only. The `'*'`
  catch-all and the `/become-driver` page are gone. Anyone who is not an
  approved driver, offline sign-ins included, is told: "Apply in the
  customer app, or wait for approval if you already have." A new sign-up
  files its courier request in the vehicle step and is then told the same.
* fix(customer): "Sign up to deliver" opens the vehicle-details form and
  sends the courier request (`EmbeddedWidgets.becomeDriverPage`, now
  `CourierRequestPage`). Before, nothing declared it, so the tile crashed.
* The vehicle form and its image picker moved to `lib/src/common`. The
  driver paths re-export them.
* Needs auth_sdk >= 1.18.0.

## 1.28.1

* fix(icons): the vehicle details camera button and the status rail tick
  draw Remixicon instead of Material `Icons.*`. Declares
  `remixicon: ^1.4.1` (it was only reached through base_sdk).

## 1.28.0

* feat(driver): active delivery live activity (design section 3a).
  `DriverLiveActivity` follows `HomeNotifier`'s state under one key
  (`driver:active`), so the driver never sees two entries.
  - During a delivery it reads "Go to restaurant" or "Go to customer ·
    order #id". It has three segments and a scooter tracker, and the
    subtitle carries the address and any cash to collect.
  - It shows "Due HH:mm", never a red timer.
  - Its actions are Navigate and Delivered. Delivered opens the
    proof-of-delivery step and never completes the order.
  - Between deliveries it reads "Online · waiting for orders", with no bar.
  - It cannot be swiped away while the driver is online, and it is removed
    when the driver goes offline.
* Requires base_sdk >= 1.76.0 (comms_sdk >= 1.19.0 draws it).
* Tests: `test/driver_live_activity_test.dart`.

## 1.27.0

* Demo runs the REAL courier repositories through base_sdk 1.73.0's
  `DemoGatewayInterceptor`. `DriverDeliveryDependencies` always registers
  the real orders, parcel, courier, route, deposit, load and POI
  repositories and registers `assets/demo/delivery`, whose `<cmd>.json`
  fixtures (shipped from `templates/assets/demo/delivery`) carry the data
  the demo twins served. Deleted the seven `Demo*Repository` classes and
  the hook's demo-session listener. A trimmed `DemoDeliverySeed` stays for
  the three legacy REST calls the interceptor cannot answer (vehicle types,
  parcel marketplace, parcel detail) and for the demo map anchor. Demo
  writes are acknowledged but reads no longer change after them. Requires
  base_sdk 1.73.0.

## 1.26.1

* Driver screens (deposit, load, home, POI, profile and status sheets) now follow the app's light or dark mode: hardcoded light fills and dark ink use the theme-aware AppStyle colours, and static theme reads now come from Theme.of(context).

## 1.26.0

* A PLACE HAS AN OWNER, AND THE OWNER IS A PERSON WITH A PHONE. A driver
  standing at a spaza now asks who runs it and types a first name, a last
  name and a number; the number is the part that matters.
  * `Point Of Interest` grows `owner_name`, `owner_phone` and `owner_user`
    (Link -> User, read_only). The driver cannot set the third for the same
    reason he cannot set `created_by_deliveryman`: naming an owner is his to
    do, deciding which ACCOUNT that owner is, is not.
  * `create_poi` takes `owner_first_name`, `owner_last_name`, `owner_phone`
    and `owner_confirmed_user`, and LOOKS THE NUMBER UP BEFORE IT WRITES
    ANYTHING - the number as typed, then with a leading `+`, then by its
    last nine digits, so "0000000001", "+27000000001" and "27000000001" all
    land on the same person. An account that holds it is LINKED; only a
    number nobody holds gets a fresh Website User, keyed by a sha1 of the
    digits (`owner-<digest>@place-owner.invalid`), with no password and no
    welcome email. One person running four spazas is one account with four
    places, not four accounts.
  * A DRIVER DOES NOT GET TO RENAME SOMEBODY. A number on file under another
    first name raises the new `PoiOwnerMismatch` - its own exception class -
    NAMING the first name on file, and writes nothing at all. The Add a
    place sheet turns that into "is this the same person?" and re-sends with
    `owner_confirmed_user` only on a yes.
  * THE FIRST NAME IS REQUIRED for the kinds of place that ARE a business
    (`spaza shop`, `stockist`, `other`) and optional for a landmark or a
    gate, which are nobody's. The sheet mirrors that rule so the commit
    stays inert rather than posting a call it knows will be refused.
  * New whitelisted `api.poi.lookup_poi_owner` answering
    `{"found", "first_name", "last_name", "places_count"}`, gated exactly as
    the rest of the POI surface is. The sheet calls it as the driver LEAVES
    the number field - not on every digit - and fills the name in, saying
    how many places that person already runs.
  * NONE OF IT IS PUBLIC. `CUSTOMER_POI_FIELDS` carries no owner column, so
    no customer read can answer with a person's name, number or account.
* SELLING AT A PLACE NOW ASKS WHETHER HE IS AT IT. A sale attributed to a
  point is what teaches the round "this corner buys", so a sale booked at a
  point two streets away teaches it something false.
  * New `PoiProximity.confirmMetres` (50 m, twice the server's own 25 m
    duplicate radius) and a `metresBetween` on the same great-circle maths
    `route_utils.haversine` measures with. Past it the sell screen names the
    distance and the place and asks.
  * IT ASKS, IT NEVER BLOCKS. A van day has too many honest reasons to be
    further off than a fix likes, and an UNKNOWN distance asks nothing at
    all: a phone that would not give a fix is not evidence that he is
    somewhere else, and a refused location permission must not become a
    dialog on every sale.

## 1.25.0

* POI SHOP SCOPE NOW FOLLOWS THE SHOPS A DRIVER DELIVERS FOR. Ray,
  2026-09-18: "driver doesnt own a shop, he either deliver for every shop in
  the platform or specific ones if choosen". 1.24.0's resolver fell back to
  the shops the driver OWNS (`Shop.user`) once his loads and orders ran out,
  which could only ever place a driver who happened to own the shop he
  drives for - the one shape that does not exist. That fallback is gone from
  the driver path entirely.
  * THE NEW ORDER, which `create_poi`, `get_nearby_pois`, `get_poi_route`
    and `get_poi_sales` all read: the shop of an OPEN LOAD first (two open
    loads and no shop named still asks which); then the shops he DELIVERS
    FOR - every shop on the platform when nothing restricts him, the
    restricted set when something does. One candidate is used without
    asking; two or more and `create_poi` raises an ask that NAMES the
    candidates, while the reads scope to all of them.
  * WHERE THE RESTRICTION LIVES, because the platform holds no positive
    per-driver shop list: `Shop Deliveryman Settings` is per shop and has no
    driver column, and an admin assigning work picks any User with no shop
    test at all. The one per-driver shop row that exists is `Shop Ban` - the
    rows `get_banned_shops` already reads - so an unbanned driver delivers
    for every shop and a banned one delivers for the rest.
  * `is_platform_wide` still comes ONLY from the admin-set Deliveryman
    Profile flag, and a platform-wide driver is no longer stopped by an
    ambiguity his point does not depend on: the shop is resolved only when
    the answer is going to be used.
  * New whitelisted `api.poi.get_my_poi_shops` answering
    `{"shops": [{"name", "shop_name"}], "unrestricted": 0|1}` - what the Add
    a place sheet's picker reads. It takes no argument, so a driver cannot
    read another driver's shops.
* ADD A PLACE NO LONGER NEEDS A LOAD. Both 1.24.0 entry points hung off one
  (the load card's fourth action, the sell screen's place row), so a driver
  running orders or driving back empty had nowhere to file the corner he had
  just passed.
  * A new `AddPlaceCard` on the driver home sheet, deliberately NOT gated on
    `hasOpenLoad` the way `MyLoadCard` beside it is, and an "Add a place"
    action on the route page beside the route-source chips.
  * `AddPoiSheet` takes a `shop`, and the load card and the sell screen's
    place row both pass the load's own shop into it. A driver carrying two
    open loads used to reach the server's "which shop" ask through a screen
    that hid the sentence behind one friendly line and gave him no way to
    answer; the card he taps now answers it before the sheet opens.
  * Off a load the sheet reads `get_my_poi_shops`: one shop is filled in
    silently, several are offered as a list, and the commit stays inert
    until he has said which - the server will not guess which round a place
    belongs to, and guessing would file the round's knowledge against the
    wrong shop.

## 1.24.0

* POINTS OF INTEREST, the driver's half: shared local knowledge, filed while
  passing. A point is a PLACE - the spaza shop on the corner, the stockist
  two streets down, the landmark a new driver would otherwise miss, the gate
  a truck has to use - and the driver adds one as he goes past, with or
  without a sale at it. Until now everything a driver learned on a round
  left with him.
  * SCOPE IS THE MODEL. A point defaults to the shop of the load he is
    working, so what he learns stays with the shop whose round produced it.
    A new admin-set Deliveryman Profile flag
    (`contributions_are_platform_wide`, beside `can_convert_cod_to_credit`)
    makes everything he files platform-wide instead. THE DRIVER CANNOT SET
    IT: `update_deliveryman_settings` drops the key like it drops the COD
    conversion grant, and `create_poi` has no argument for the flag or for
    the author at all - both come off the session and that profile.
  * New `Point Of Interest` doctype in `map/frappe` (label, type, optional
    free-text `custom_type`, coordinates at 8dp, address, note, shop,
    platform-wide flag, authoring driver, active), System-Manager-only like
    every fleet doctype, with the driver-facing writes going through
    `@frappe.whitelist()` defs that assert on `frappe.session.user` and
    write with `ignore_permissions` - the same authorisation shape the rest
    of the driver surface uses.
  * TYPES REUSE CORE'S admin-extendable `Location Type` doctype rather than
    a Select, so a tenant adds its own kinds of place from its own admin
    with no release. `get_poi_types` seeds `spaza shop`, `stockist`,
    `landmark`, `gate` and `other` on first ask, insert-if-missing and
    idempotent, and never edits core's doctype. A competitor is NOT one of
    them: a competitor belongs to a shop or a business, not to a place on a
    map.
  * `other` is the one type that takes the driver's own words
    (`custom_type`, required for it and ignored for every other type). That
    text is deliberately never promoted into a Location Type row by the
    API - driver free text would fill the option list with typos and near
    duplicates - so an admin promotes a recurring one, which re-types the
    points that used it in the same call.
  * ONE CORNER, ONE POINT: an active point of the same type within 25 m is
    handed back with `duplicate_of` instead of a second pin being filed, and
    the app treats that answer as a SELECTION rather than a failure. The
    guard deliberately ignores shop scope - two drivers on different rounds
    must not each plant a point on the same corner.
  * THE ROUTE COMES FROM POINTS, NOT FROM SALES. `get_poi_route` maps the
    visible points onto the same stop dicts `get_driver_route` builds and
    hands them to the SAME optimiser (`route_utils.order_stops`); nothing
    re-sorts its answer. In the app it is a `source` argument on
    `CourierRouteRepositoryFacade` and a toggle at the top of the existing
    route list, not a second page - the driver is reading a numbered list of
    places to drive to either way.
  * WHAT THE CUSTOMER SEES is a separate, admin-held decision on this
    module's own `Location Type Visibility` doctype (one row per type, one
    check). `spaza shop` ships approved because everybody already knows
    where it is; any other kind of business waits for an admin, and a type
    with no row is not visible. `get_customer_pois` is the one guest-readable
    def on the surface (a customer looks before signing in, as
    `get_nearest_delivery_points` does) and answers the public half only -
    name, kind, coordinates, street address. Never the note the driver left,
    never the shop the point is scoped to, never who filed it. The customer
    map page itself is not wired here.
  * THE ADMIN IS NOT THE FRAPPE DESK, so the vocabulary is maintained over
    whitelisted defs guarded by the roles predicate:
    `admin_list_location_types`, `admin_create_location_type`,
    `admin_set_type_visibility`, `admin_list_custom_types` and
    `admin_promote_custom_type`.
  * A LOAD SALE CAN NAME THE PLACE IT WAS MADE AT. "At this place" on
    `/load/sell`, seeded from the driver's own one-shot fix, passes `poi`
    through `createLoadSale` - and only when he named one, because a sale at
    no particular corner must not send an empty key. Optional and staying
    optional: the round learns which corners buy from the ones he names, and
    the commit never waits for one.
  * "Add POI" is a fourth action on the load card - the only one that costs
    him nothing, so it is enabled even on a load he can no longer sell
    from - and the same sheet is the way out of the sell screen when nothing
    around him is the place he is standing at. A modal sheet, not a route:
    he opens it while passing and lands back where he was.
  * POI pins on the driver home map, with the kind of place beside the name
    in the info window; tapping one opens the PLACE - what was filed and
    what has been sold there (`get_poi_sales`, with the count, the total and
    the last visit) - rather than navigating.
  * `DriverPoiRepositoryFacade` on map's `api.poi.*` defs through base_sdk's
    universal platform gateway, registered by `DriverDeliveryDependencies`
    as the seventh courier facade with an offline twin that knows NO points:
    filing one puts a place on every other driver's map and, for an approved
    kind, on the customer map, so an offline session standing in front of
    nothing must not add to what the round believes.
* The `poi` link on Order that `get_poi_sales` and `create_load_sale` read is
  commerce's half of this seam and lands in parallel. The column is checked
  by name first, so a site that does not carry it yet answers an EMPTY sales
  history rather than an error - the point still opens, it just has no
  history on it yet.

## 1.23.0

* VAN SALES, the driver's half: the shop issues a LOAD to the driver (a
  consignment order), he SELLS from it at each stop, RETURNS what he did
  not sell, and the load is CLOSED - with anything neither sold nor
  returned charged to his wallet at the load's unit price. Until now the
  driver app had no surface for any of it; the stock on his van was
  invisible to him and to the phone.
  * New routes in `app_type.driver`: `/load` ("My load"), `/load/sell` and
    `/load/return`, each an installed `@RoutePage` shell over an SDK plane
    (the deposits-page precedent - SDK `lib/` pages never get a generated
    route class).
  * `/load` lists every OPEN load: the shop that issued it, each line's
    issued / sold / returned / remaining with the product title and its
    unit, and the value still on the van struck at the load prices. Three
    actions in the order a day goes - Sell, Return, Close load. No load is
    one plain sentence and no call to action: a driver cannot issue
    himself a load, only the shop can.
  * `/load/sell` steps each line up to the server's own `remaining_qty` -
    the plus goes inert AT the cap rather than letting him dial past a
    figure the server would refuse - with a live total at each line's
    `unit_price`, an optional note, and a confirm that answers with the
    order id and the cash to collect. The customer field names the one
    case this version can book, the walk-in on the driver's own account
    (no customer on the wire); a picker lands when commerce grows a
    walk-in customer create for this seam.
  * `/load/return` is the same steppers and the same cap with no money
    figure - a return is not a refund - and says plainly what happens to
    what he does not return.
  * "Close load" states the charge BEFORE the button that causes it, with
    what it would come to right now, and the summary that follows reads
    the per-line variance and the total off `close_load`'s own answer
    rather than computing a figure that could disagree with the charge the
    ledger took.
  * A "My load" tile on the driver home, beside the cash-on-hand card and
    gated the same way that card is (`if (home.report.cashOrderCount > 0)`
    -> `if (loadState.hasOpenLoad)`): cash on hand is the shop's money in
    his pocket, this is the shop's stock on his van. Most drivers never
    see it, which is correct.
  * `DriverLoadRepositoryFacade` on commerce's `api.order.load.*` defs
    through base_sdk's universal platform gateway (`get_my_load`,
    `create_load_sale`, `return_load`, `close_load`), registered by
    `DriverDeliveryDependencies` as the sixth courier facade with an
    offline twin that serves NO load: a load is stock a real shop handed a
    real driver and the three writes move money, so an offline session
    must not practise a settlement that can never happen.
  * Every write re-reads its load from the SERVER'S answer instead of
    decrementing anything client-side - a client doing its own subtraction
    would drift from the figure the next sale is validated against.
* Two fixes on the serializer path 1.22.3 opened:
  * `map`'s `fetch_current_order` answered a raw `doc.as_dict()` while
    every list endpoint answered `serialize_deliveryman_order`, so THE ONE
    ORDER THE DRIVER IS ACTUALLY ON arrived with no nested shop
    coordinates, no payment tag and no `details` - the "Order information"
    sheet opened empty on it. It now goes through the same serializer,
    selecting the columns that serializer reads.
  * `details[].stock.product` carried no `unit`, so `product_item.dart`'s
    "Amount - N <unit>" drew the number and then nothing. The product
    sub-dict now carries `unit: {id, translation: {title}}`, fetched in
    ONE more batched query for the whole page; a Product doctype without
    the link degrades to no unit rather than losing the titles with it.

## 1.22.3

* The driver app's "Order information" sheet renders the order's products
  again. `foods_page.dart` has always listed `order.details` and
  `product_item.dart` has always read
  `details[].stock.product.translation.title`, `details[].quantity` and
  `details[].total_price` - but the deliveryman serializer
  (`delivery/frappe/.../delivery_man.py`, `serialize_deliveryman_order`)
  built its row out of scalar Order columns only and never emitted
  `details`, so the list was empty for every order and the sheet's
  empty-details fallback re-fetched the same detail-less order.
  * The serializer now attaches `details`, grouped from the Order
    doctype's `order_items` child table ("Order Item": product, quantity,
    price, discount), shaped exactly for the driver SDK's
    `Details`/`Stock`/`Product` models: `id`, `order_id`, `quantity`,
    `total_price` (price x quantity), `discount` and
    `stock: {id, price, quantity, product: {id, uuid, translation:
    {title}, img}}`. The payload stays lean - no product description (the
    sheet renders a side-dish block whenever `translation.description` is
    non-null), no gallery, no extras.
  * The fetch is batched: `_fetch_order_details` runs one child-table
    query and one Product query for a whole page regardless of how many
    orders it holds, so `get_deliveryman_orders`, `get_available_orders`
    and the map SDK's `get_driver_orders_paginate` (which delegates to
    the first) pay two queries per page rather than two per order.
    `get_deliveryman_order_details` fetches its single order's items
    itself.
  * A deleted product falls back to its docname as the title rather than
    dropping the line, and shells whose orders module has no Order Item
    table degrade to `details: []` - the state the app already handles.
* No Dart change: this release carries the backend fix the installed
  driver templates were already written against.

## 1.22.2

* The standalone harness can finally load this SDK's whole test suite.
  `TrKeys` entries this SDK's pages reference are declared in
  `manifest.json` (`tr_keys`, plus the `app_type.driver` block) and are by
  design absent from raw base_sdk: the installer injects every installed
  SDK's manifest keys into the HOST app's copy of base_sdk's `TrKeys`,
  between the `// @sdk-tr-keys-start` / `// @sdk-tr-keys-end` markers
  base_sdk carries for that purpose. Resolved standalone, base_sdk comes
  from the workspace checkout and that marker region is empty, so every
  `TrKeys.<key>` failed to compile and ten test files never loaded.
  * `tool/inject_tr_keys.dart` (new, the merchants_sdk / lms_sdk pattern)
    performs the same injection the installer does, from the same single
    source of truth (`manifest.json`), into the same marker region of the
    RESOLVED base_sdk checkout, with the same collision rule - a key
    base_sdk already declares outside the markers is skipped, base wins
    (`juvoBenefit` is the one such key today). It is idempotent, writes
    only inside the markers, and commits nothing anywhere. Run it from
    `delivery/dart` after `flutter pub get`:
    `dart run tool/inject_tr_keys.dart`. Nothing is added to `TrKeys` by
    hand, and the standalone harness cannot drift from compose because
    both read the same map.
  * `test/tr_keys_injection_guard_test.dart` (new) fails with the exact
    regeneration command whenever the resolved base_sdk is missing a
    manifest key - ONE actionable failure instead of 58 undefined-getter
    errors taking down the driver suite - and additionally pins the other
    direction: every `TrKeys.<name>` referenced anywhere in `lib/`,
    `templates/` or `test/` must be declared by this manifest or by
    base_sdk itself, so a key added to the source but not to the manifest
    is caught here rather than in a composed host.
* `test/demo_driver_details_test.dart` imports
  `package:base_sdk/src/handlers/api_result.dart`. `ApiResult.when` is not
  missing from base_sdk - it is a member of the generated
  `ApiResultPatterns` extension, and a Dart extension only applies where
  its defining library is imported. This file was the one caller that
  imported neither that library nor the barrel that exports it (every
  other test in this package already imports it directly), so its two
  `result.when(...)` calls were the only `undefined_method` failures of
  their kind.

## 1.22.1

* Profile settings pane: give the embedded editor a Material ancestor and
  bound the header row; fixes the error box and overflow at plane widths
  (Guided Tour run 34219676531, paas_driver at 4e016066, both tablet legs
  - 1066 dp three planes and 800 dp two planes; the phone sheet was
  fine). `17-users_profile_settings` showed the detail plane as a Flutter
  error box: `No Material widget found. IconButton widgets require a
  Material widget ancestor` at the composed
  `lib/presentation/pages/profile/widgets/edit_profile_modal.dart:156`
  (seven of them - the camera button and every text field), then
  `A RenderFlex overflowed by 99702 pixels on the right` at the header
  `Row` (`:124`, `constraints: 0.0<=w<=314.2`, `size: 314.2 x 100000`).
  * Cause: `EditProfileModal(embedded: true)` (1.21.5) is rendered by
    base's routed profile host as a `PlaneHost` plane - Row, Expanded,
    Planes, Builder - straight under the MaterialApp, with no Scaffold
    and no sheet between the app and the form, and the host's theme is
    Material 2 (`useMaterial3: false`), whose `IconButton` and
    `TextField` assert a `Material` ancestor. The sheet the phone opens
    has the bottom-sheet route's Material, which is why it never showed.
    Each control that failed to build was replaced by Flutter's
    `ErrorWidget`, whose render box asks for 100000 x 100000; the header
    row's avatar `Stack` is a non-flex Row child, so it got unbounded
    width, took the box's 100000 and overflowed the row - the second
    error is the first one's box.
  * Fix (`templates/pages/driver/profile/widgets/edit_profile_modal.dart`
    only): the embedded branch returns the form on a
    `Material(type: MaterialType.transparency)` - the plane's surface
    still shows through - and the avatar `Stack` sits in a
    `SizedBox.square(dimension: 50.r)`, the square its overlay and
    `ShopAvatar` already draw, so nothing inside it can size the row. The
    sheet branch is untouched (`DriverSheetSurface(child: body)`); on a
    phone the header measures exactly as before wherever `50.r >= 48`
    (every phone the 375 dp design covers), the avatar square having
    been the Stack's largest child.
  * `test/driver_profile_settings_pane_render_test.dart` pins it. The
    template cannot be pumped from this package (its import chain carries
    the composer's `${package}` placeholder, like the driver home and
    order card tests), so the widget tests pump the header row it draws -
    the real `ShopAvatar` and `UnderlinedBorderTextField` templates -
    inside the real `PlaneHost` under the host's M2 theme at both tour
    widths: bare, the row throws `No Material widget found` and the one
    `RenderFlex overflowed` with the `ErrorWidget` in the avatar and the
    row 100000 tall, at 314 / 361 dp exactly as the tour reported; under
    the shell the fix installs it renders clean with the avatar 50 x 50;
    the bound holds even against an `ErrorWidget` placed in the camera's
    seat, and without the bound the Material alone still overflows; the
    same row under a Material at phone width never failed. Source tests
    pin the transparent Material on the embedded branch alone, the
    untouched sheet return and the bounded Stack.

## 1.22.0

* Demo repositories follow the runtime demo session (demo login phase 2,
  base_sdk 1.61.0 / core #184 `DemoSession`). Every demo seam in this SDK
  now asks `DemoSession.demoActive` - the compile-time `IS_DEMO` build OR
  the runtime session a server-marked account opens after a real sign-in -
  instead of the compile-time `AppConstants.isDemo` alone. Nothing on
  screen changes; a release build with neither on behaves exactly as
  before.
  * `lib/src/driver/di/driver_delivery_di.dart`:
    `DriverDeliveryDependencies.register` registers the five courier
    facades (CourierOrders / CourierParcel / Courier / CourierRoute /
    DriverDeposit) through a demo-aware slot that reads the switch at
    registration time, and keeps ONE listener on `DemoSession.instance`
    (added once; a second `register` with the same container adds
    nothing) that drops the facades this hook itself registered
    (`isRegistered`-checked) and registers the other twin when the session
    flips - after login, before the app routes on, and again on sign-out.
    A facade a host pre-registered is never touched. Nothing throws at
    boot, and a boot that restores an active session registers the demo
    twins directly.
  * `driver_launch_window.dart` (the launcher's unregistered-facade
    fallback), `courier_location_fix.dart` (`pinnedBuild`, the pinned GPS)
    and the installed driver `profile_page.dart` (the delete-account row
    gate) read `DemoSession.demoActive` per call; none of the three can be
    on screen at flip time, so a plain read is enough and no widget
    listens.
  * `test/demo_session_di_test.dart` pins it: the real types with the
    session off, the Demo* twins after `activate()`, the real ones back
    after `clear()`, a host's own facade surviving the flip, a double
    `register` staying single, and a source contract that no
    `AppConstants.isDemo` read remains in lib/ or templates/.

## 1.21.5

* Tablet: the driver's Profile settings open as the profile's DETAIL PANE
  at plane widths instead of an END-anchored bottom sheet (Ray 2026-09-08,
  the sheet fork ruling: "sheet = PHONE, plane widths get a pane" - the
  sheet left an empty band beside itself at 385 dp and was cut in the
  store crop). Requires base_sdk 1.60.11. The installed shell
  (`profile_page.dart`) supplies `DriverProfileActions.profileSettingsDetail`
  - `EditProfileModal(embedded: true)`, a new pane rendering mode of the
  sheet's form: no `DriverSheetSurface` card, top-aligned in the plane
  with its title, avatar, fields, vehicle row and Save, and Save leaves
  the pane through `ProfileSectionNavigator.close` (back to the Order
  history default) instead of popping the route. `DriverProfileSections
  .register` puts it on the registry as `editProfileDetailBuilder`, so the
  header pencil opens the pane through base's host; the Profile settings
  row and the shell's `_openProfileSettings` try
  `ProfileSectionNavigator.openEditProfile` first and fall back to
  `showCustomModalBottomSheet`. On a phone the seam answers false, so the
  sheet opens byte-identical to 1.21.4. Follow-up (users_sdk, not this
  change): the tour's `users_close_profile_settings` chapter pops the
  navigator while it can; at plane widths there is no sheet to pop, so
  it pops the profile route itself - harmless as the last chapter.

## 1.21.4

* Tablet: the driver order card lays out inside a plane (Guided Tour run
  34166841914, paas_driver main at 7c919273, tablet FIRST attempt at
  1600x2560 / 240 dpi = 1066 dp, three planes: `flutter test` exited 1 on
  `A RenderFlex overflowed by 676 pixels on the right` at the composed
  `lib/presentation/component/orders_item.dart:200`, four times - one per
  history row - so the tour fell back to its 800 dp native retry and the
  landed tablet stills silently dropped to the two-plane geometry).
  * Cause: `templates/components/driver/orders_item.dart` sized the
    customer row's address and name / phone lines to
    `MediaQuery.sizeOf(context).width - 124.w` - the SCREEN's width. On a
    phone that is the card's width. Since 1.21.3 the card also renders in
    the profile host's DETAIL plane (`OrderHistoryPane`), which at 1066 dp
    is `(1066 - 2 * 14) / 3 = 346` dp wide: the row had 314 dp and was
    handed 990 (`32 + 16 + (1066 - 124)`; ScreenUtil is 1:1 on a
    non-compact window). At 800 dp the profile keeps both planes and the
    history renders full width, which is why the retry never saw it.
  * Fix: the column is `Expanded` (it takes the row's width) and the two
    fixed widths become a `ConstrainedBox` `maxWidth` cap, so a phone lays
    the lines out at exactly the width it always had while a plane bounds
    them. Nothing else on the card changes.
  * `test/driver_orders_item_layout_test.dart` pins the contract on the
    template source: the template's `order_detail.dart` import chain
    carries the `${package}` placeholder, so this package cannot pump it
    (the same reason the driver home tests read their template). Verified
    in a composed driver harness: the card in the 346 dp detail plane at
    1066 dp lays out with no exception, the 800 dp and phone controls are
    unchanged, and the phone address is still `width - 124.w` wide.

## 1.21.3

* Tablet: the driver profile opens a DEFAULT section in the plane host's
  detail plane (tablet audit 2026-09-07, 16-users_profile: the third
  plane stayed empty). base_sdk 1.60.10 (core #181) added
  `ProfileSection.detailBuilder`, `ProfileSectionRegistry.defaultSectionId`
  and `ProfileSectionNavigator.open`, and its `GenericProfileRoutePage`
  seeds the default section's detail into the third plane on a
  three-plane screen. Adopted for the driver:
  * `lib/src/driver/presentation/profile/driver_profile_sections.dart`:
    `DriverProfileActions.orderHistoryDetail` (optional `WidgetBuilder`)
    is the rows section's `detailBuilder`; when the shell supplies one,
    `register` sets `defaultSectionId ??= delivery.driver_rows`
    (`DriverProfileSections.defaultSectionId`). The **Order history** row
    goes through `ProfileSectionNavigator.open` before its push, so on
    planes it opens beside the profile and on a phone it pushes exactly
    as before.
  * Which section, and why: the driver profile has ONE content section
    (the row list), so the choice is which row's content its detail
    carries. Income would be the driver's first pick, but it is
    revenue_sdk's route page (its own Scaffold, tabs and withdraw flow) -
    embedding it needs a revenue_sdk change, recorded as a follow-up.
    Order history is the courier's own record, the list the header's
    delivered / last-profit figures summarise, and this SDK's page, so
    it embeds without a second Scaffold.
  * `templates/pages/driver/order_history/order_history.dart`: the page
    is split into `OrderHistoryPage` (route: Scaffold, app bar, pill,
    filter - unchanged on screen) and the new `OrderHistoryPane` (the
    fetch on mount, loading state and pull-to-refresh list; with
    `heading: true` it leads with the page's title and subtitle as plain
    text for a plane with no app bar). The routed page renders the pane
    under its app bar, so the two can never drift.
  * `templates/pages/driver/profile/profile_page.dart`: plane widths now
    render base's `GenericProfileRoutePage` (the seam, the detail plane,
    the third-plane seeding and the same bottom-END corner pill this
    shell drew) instead of a `PlaneHost` of its own; the shell hands the
    rows section `orderHistoryDetail: OrderHistoryPane(heading: true)`.
    The phone branch (GenericProfilePage in a one-plane host with the
    bottom-centre pill) is byte-identical.
  * Requires base_sdk >= 1.60.10 (`_comment_requires_host`); base_sdk is
    a path dependency, so no pin moves.
* `templates/tour/delivery.tour.yaml` is unchanged and needs no change:
  the profile step's route, finder and caption stay, and users_sdk's tour
  still taps the Profile settings row by its title. Demo seeds untouched.
* Version 1.21.1 -> 1.21.3 (pubspec 1.3.1 -> 1.3.3): 1.21.2 is the driver
  map dark-style PR on its own branch; whichever merges second takes the
  higher number.

## 1.21.2

* Dark mode: the driver home map (tablet audit 2026-09-07, 05-driver_home
  LIGHT in dark mode - mean luminance 199) shipped its `GoogleMap` with no
  style at all, so the native map painted Google's daylight tiles under
  chrome that resolves with the mode. The map now takes base_sdk's own
  night style - `AppMapThemes.mapDarkTheme` (`map_themes.dart`: dark
  geometry, muted labels, the standard Google night JSON), which base has
  carried unused since the refork - through the new
  `DriverMapStyle.forMode()` (`lib/src/driver/presentation/widgets/
  driver_map_style.dart`): the theme JSON-encoded once, returned while
  `AppStyle.isDark`, `null` (the plugin's daylight default, exactly what
  the map drew before) otherwise. Light mode is unchanged; the off-duty
  desaturation stays the paint-time `ColorFiltered` it was and composes
  over either style. Camera, markers, polygons, polylines and padding are
  untouched.
* The driver delivery-zone editor lives in zones_sdk (its
  `templates/pages/driver/profile/delivery_zone/delivery_zone_page.dart`)
  and takes the same style and `DeferredMapSurface` from this package in
  zones_sdk 1.5.1; that page's fixes are recorded there.
* `templates/tour/delivery.tour.yaml` is unchanged and needs no change:
  no step's route, finder, caption or seed moves, and no element is added,
  renamed or removed. Demo seeds untouched.
* Version 1.21.1 -> 1.21.2 (pubspec 1.3.1 -> 1.3.2) so version-aware cache
  reconciliation re-extracts the SDK.

## 1.21.1

* Dark mode: the driver screens the profile links to were drawn on
  polarity-PINNED light surfaces (`AppStyle.white`, `AppStyle.bgGrey`)
  holding ink that DOES resolve with the mode, so in dark mode the ink
  turned white while the surface stayed white and the content
  disappeared. Same class as base_sdk's `ForgotTextButton` (core #178,
  base_sdk 1.60.7) and the same fix: the widget reaches for the
  mode-resolving token instead of the pinned constant. The palette is
  untouched - `AppStyle.white` / `black` / `bgGrey` keep their values and
  their light-only call sites across the fleet.
  Surfaces now resolve through the tokens the courier profile already
  uses since 1.21.0 (`cardDark` / `cardDarkAlt` / `surfaceDark`), and the
  inks and rules pinned ON those surfaces through `textPrimary` /
  `strokeDark`:
  * **Order cards** - `components/driver/order_item.dart` (the four cards
    of the order detail: the 18+ ID warning, the shop and customer
    address blocks, the totals row and the courier note) and
    `components/driver/orders_item.dart` (the list card plus its two
    round icon chips, whose `Icon()`s carry no colour at all and so
    vanished into the chip).
  * **Order detail chrome** - `components/driver/order_detail.dart`
    (the outlined "Order information" button and the "Order image" tile,
    both drawn with a pinned near-black rule and label on the
    TRANSPARENT sheet ground), `components/driver/product_item.dart` and
    `pages/driver/home/widgets/foods_page.dart` (the item list, its
    price table and the rule between rows).
  * **The delivery sheet and its dialogs** -
    `pages/driver/home/delivery_bottom_sheet.dart` (the sheet ground, the
    cash-to-collect banner, the age-verification and cancel dialogs),
    `widgets/approve_dialog.dart`, `widgets/rate_customer.dart` and
    `components/driver/image_dialog.dart`.
  * **Parcels** - `pages/driver/home/parcel_bottom_sheet.dart` (sheet
    ground, COD banner, cash dialog) and `pages/driver/parcels/
    parcel_item.dart`, whose card carried NO explicit ink at all.
  * **Route** - `pages/driver/route/route_page.dart`: the page ground,
    the dispatch-note card, every stop card and the Done / Skip labels.
  * **Page grounds** - `orders_page.dart`, `order_history.dart`,
    `parcels_page.dart`, `parcel_history.dart` scaffolds, and the two
    map-chrome pills on `home/home_page.dart` (the online toggle and the
    my-location button, whose `Icon()` was invisible on it).
  * **Shared components on a transparent sheet** -
    `components/driver/maps_list.dart` (bare `Text` on a white card),
    `components/driver/filter_screen.dart`,
    `components/driver/custom_date_picker.dart`,
    `components/driver/restaurant_item.dart` and
    `components/driver/text_fields/underline_bordered_text_field.dart`,
    whose field label and description ignored the `isDarkMode` its own
    value and cursor already honour.
  * **Profile dialogs** - `profile/widgets/cancel_dialog.dart`,
    `profile/widgets/logout_modal.dart` (the outlined Cancel button
    inherited `CustomButton`'s pinned `textColor` default on the dark
    sheet), `profile/edit_car.dart` (the vehicle-photo dropzone rule and
    a field label the 1.21.0 sweep missed) and, in lib,
    `infrastructure/services/courier_helpers.dart`'s photo-source dialog.
* Two inks stay PINNED because their ground is `AppStyle.primary`, not a
  card, and black-on-orange is the fleet's pairing (it is `CustomButton`'s
  own `textColor` default): the route page's **Done** button label, and
  the **selected day** in `components/driver/custom_date_picker.dart` -
  the latter now declares `selectedDayTextStyle` explicitly, because
  `dayTextStyle` would otherwise have covered the highlighted day too.
  Measured: resolving those two would have taken the Done label from
  4.91:1 to 2.94:1, i.e. made the fix worse than the bug. The picker's
  config also becomes a getter so the styles re-resolve when the mode
  changes instead of freezing at `State` construction.
* NOT changed, deliberately: the self-consistent PINNED PAIRS, where a
  near-black chip carries white ink (the phone / SMS call buttons, the
  route stop-sequence badge, the `AppStyle.black` confirm buttons) and
  the avatar image backdrops and error circles. Their labels stay legible
  in both modes - only the pill loses its edge against a dark card - so
  they are a design call, not this invisibility bug, and flipping them
  would be a visible dark-mode redesign rather than a polarity fix.
* Light mode is unchanged in substance: the pinned light values are
  replaced by the light halves of the same resolving pairs
  (`white` 0xFFFFFFFF -> `cardDark`'s light 0xFFF9F9FB, `bgGrey`
  0xFFF4F5F8 -> `surfaceDark`'s light 0xFFECECEF, `black` 0xFF232B2F ->
  `textPrimary`'s light 0xFF1B1B20) - the fleet light palette every other
  fixed screen already converged on, and every one of those pairs stays
  far above the WCAG floor.
* `templates/tour/delivery.tour.yaml` is unchanged and needs no change:
  no step's route, finder, caption or seed moves - every finder goes
  through a route name or a translated string, and no element is added,
  renamed or removed. The demo seeds are untouched.
* manifest.json 1.21.0 -> 1.21.1.

## 1.21.0

* The driver profile now renders on base_sdk's generic profile host
  (approved design strip section 1: the unified header unit, the title /
  theme-toggle / sign-out top row and frame 1c's two-plane spread on EVERY
  profile page) instead of the standalone page
  `templates/pages/driver/profile/profile_page.dart` used to be - the
  tablet audit's "driver profile is not on the host" defect. The installed
  file keeps its route name, path and constructor (`ProfileRoute`,
  `/profile`) and is now a host route shell: `GenericProfilePage` inside a
  `PlaneHost` / `PlanePage(span: PlaneSpan.two)` (the universal profile cap),
  registering the driver's content on `ProfileSectionRegistry` the way
  merchants' restaurant_page.dart and marketplace's ProfileRoute shell do.
  Nothing the old page showed is gone:
  * balance, last profit and delivered-orders tiles -> the header card's
    `stats` slot (`DriverProfileStatsRow`; balance from the host's profile
    state, the rest from the courier statistics provider);
  * the row list (profile settings, delivery zone, orders, parcels,
    notifications, order history, parcel history, income, language, delete
    account - demo builds still hide the last) -> one `delivery.driver_rows`
    section of base `ProfileNavTile`s in the old order;
  * the Online helper call button -> the `delivery.online_helper` section;
  * the app-bar sign-out glyph -> the host's red top-row sign-out (chip 76),
    running the old LogoutModal's confirmed branch after the host's own
    confirmation; the settings sheet also opens from the header pencil
    (chip 109) besides the Profile settings row, which stays because
    users_sdk's tour fragment taps that row by its translated title.
  New lib file `lib/src/driver/presentation/profile/
  driver_profile_sections.dart` (`DriverProfileSections.register`,
  `DriverProfileActions`, `DriverProfileStatsRow`, `DriverProfileRows`,
  `DriverOnlineHelperSection`) holds the widgets and imports only base_sdk;
  the shell supplies the composed app's routes as callbacks. The host's
  `base.footer` meta row (app name, version, Online dot, usage badge) is
  claimed with the back-pill clearance under it, as merchants' hub does.
* Two-state nav on the profile (approved 12d): the page is pushed, so it
  carries the bare back pill - bottom-centre on a phone exactly as before,
  and at the bottom-END corner on plane widths (where `PlaneHost` parks its
  own pill), drawn by the shell with base_sdk's `FloatingBackPill`.
* The Profile settings sheet (`widgets/edit_profile_modal.dart`) and the
  vehicle sheet it opens (`edit_car.dart`) rendered transparent: base_sdk's
  `AppHelpers.showCustomModalBottomSheet` paints the sheet route transparent
  and expects the sheet to bring its own card, and neither did - on the
  tablet still the form floated over the profile's dimmed button and back
  pill. Both now sit on the new `DriverSheetSurface`
  (`lib/src/driver/presentation/widgets/driver_sheet_surface.dart`): the
  same mode-resolving pair base_sdk's `EditProfileScreen` uses (dark: the
  theme dark surface, light: the page grey), opaque, top corners rounded
  16. The sheets' fixed black inks (titles, password eyes, the vehicle
  line) resolve with the mode too, so the card reads in dark mode.
* `widgets/sections_item.dart` (the old page's row tile) is removed with
  its install entry; the rows are base `ProfileNavTile`s now.
* `templates/tour/delivery.tour.yaml` is unchanged: `driver_profile` still
  routes to `/profile` (navigation-only, no still), and users_sdk's
  `users_profile_settings` step still finds the Profile settings row.
* Requires base_sdk >= 1.58.0 (declared in `manifest.json`
  `_comment_requires_host`): the driver compose registers no
  ShopsRepositoryFacade / GalleryRepositoryFacade, and 1.58.0 is where
  `profileProvider` resolves its facades lazily (`ProfileNotifier.
  fromLocator`) instead of throwing while building the host.
* manifest.json 1.20.3 -> 1.21.0 so version-aware cache reconciliation
  re-extracts the shell into every driver compose.

## 1.20.3

* fix(tour): the `driver_available_orders` caption in
  `templates/tour/delivery.tour.yaml` wrapped to eight rows on the phone
  caption canvas, one more than the box holds, so the assembler aborted
  the phone video build on the paas_driver guided tour (run 34055656521:
  `caption for step 'driver_available_orders': 8 rows overrun the caption
  box by 21px (it holds 7)`) and the commit-back then dropped the shell's
  Play listing assets (feature graphic, icon, phone chapter videos, wide
  reel) from main. The caption now wraps to five rows at the assembler's
  geometry (DejaVu Sans Bold 64 px, 936 px wrap width, 84 px row pitch, a
  7-row box) with the same meaning: nearby orders taken with one tap, and
  the launcher's driver window showing the shop, the drop and Accept but
  never the money. Before and after:

  ```text
  Orders ready for pickup near you - *grab the next job* with one tap. On the launcher, the same job is the driver window: the shop, the drop and Accept, never the money.
  Orders ready nearby - *grab the next job* with one tap. On the launcher: the shop, the drop and Accept, never the money.
  ```

  No screen changes. Shells pick the fragment up on their next tour run:
  the composer refreshes the cache copy and captions only reach
  `tour.resolved.json`, never a committed shell file. Every other caption
  in the fragment already wraps to five rows or fewer.
* manifest.json 1.20.2 -> 1.20.3 so version-aware cache reconciliation
  re-merges the fragment into every shell.

## 1.20.2

* Driver home defers creating the Google Maps platform view until the page
  has settled and is the current route, so a page replaced within a second
  of opening (demo sign-in churn) no longer trips the plugin's
  `updateTileOverlays` channel error. The map is wrapped in the new
  `DeferredMapSurface` (`lib/src/driver/presentation/widgets/
  deferred_map_surface.dart`): one frame painted, 800 ms as the current
  route, still mounted - then the `GoogleMap` mounts; a route replaced
  inside that window never spawns the native view (the plugin's own
  un-awaited post-creation calls are what threw, from
  `google_maps_flutter_android/src/messages.g.dart`, so no guard in the
  page could catch them - paas_driver tour 34049256577, phone leg 4/17 on
  both attempts). Until then the map area is a plain surface-coloured box.
  The timer is cancelled on dispose and re-armed when a covered route
  becomes current again. Pinned by `test/deferred_map_surface_test.dart`
  and `test/driver_home_deferred_map_test.dart`. No visible screen change
  beyond the first 800 ms of the home page.
* CHANGELOG: the two bare code fences (the 1.18.2 `cutter.svg` and the
  1.17.4 location-permission log excerpts) now carry a `text` language
  tag. This file is vendored into every shell's
  `.rokct/cache/delivery/CHANGELOG.md`, where markdownlint MD040 is on,
  so `lint / Markdown Lint` was red on every paas_driver PR.

## 1.20.1

* Driver home no longer reads `ref` from its 36 s camera-idle timer after
  the page is disposed (tablet tour crash: `Bad state: Cannot use "ref"
  after the widget was disposed`). Every callback handed to the page's
  `Delayed` helper now bails out with `if (!mounted) return;` first. The
  helper lives in base_sdk (`tpying_delay.dart`) and exposes no cancel, so
  `dispose()` cannot cancel the pending timer; the guard is the fix and
  `dispose()` documents why. Pinned by
  `test/driver_home_delayed_timer_test.dart`. No visible screen change.

## 1.20.0

THE DRIVER WINDOW ON THE LAUNCHER CANVAS - approved design strip frame 53e
(Ray 2026-09-01, "all launcher screens approved"): driver mode, set by the
app the launcher found, carrying one window and no money.

* New `DriverLaunchWindow` (`lib/src/driver/presentation/launcher/
  driver_launch_window.dart`), the content of the launcher's driver window
  (chip 1255): "Order waiting" with the pick-up shop and the drop suburb,
  each with its distance when known (chip 1287), and one Accept that opens
  the driver app on the job; "Job in hand" with an Open for the order the
  driver is already working; "No job right now" with an Open when nothing
  is waiting. The launcher owns the chrome and the placement (53g).
* NO MONEY (chip 1291, ruled): the fee and the cash on hand that the frame
  used to carry are absent, not masked - `DriverLaunchJob` has no fee
  field. NO PERSON (chip 1290, open): the drop is the suburb only
  (`DriverLaunchJob.suburbOf` keeps the last segment of the address), never
  a name, a street or a number.
* DATALESS BACK SEAT (chip 1288, ruled: "data dont show on launcher when
  another mode is active"): `DriverLaunchWindow.dataless` renders the Open
  affordance alone, so the window is useful and tappable without data.
* Data comes through the same facade the driver home reads
  (`CourierOrdersRepositoryFacade`: the current order first, then the first
  available one), which in an IS_DEMO build is the seeded
  `DemoCourierOrdersRepository`; a composition with no facade and no demo
  seed, or a backend that does not answer, renders the no-job state and
  never throws.
* manifest.json 1.19.1 -> 1.20.0: top-level `integrations` inject the
  window under launch_sdk's `// @launcher-windows` marker and its import
  under `// @launcher-windows-imports` (productivity_sdk's glance pattern;
  requires launch_sdk >= 1.4.3, declared in `_comment_requires_launcher`);
  top-level `tr_keys` for the window's copy (`order.waiting`,
  `job.in.hand`, `no.job.right.now`, `pick.up`, `drop`). The mode line and
  the "set from the app found" status (chips 1257, 1283) are the launcher's
  (53k); nothing here names a package.
* Tests: `test/driver_launch_window_test.dart` covers the populated,
  in-hand, no-job and dataless states, the money and person exclusions,
  the loader against the demo seed and against a facade that fails, the
  suburb reduction and the distance derivation, and the manifest wiring.

## 1.19.3

Two more plain bugs in the installed driver home template
(`templates/pages/driver/home/home_page.dart`), no design change.

* **Position stream leaked past the page** (`getCurrentLocation`): the
  on-duty lane's `getPositionStream().listen(...)` subscription was never
  held, so nothing could cancel it — not the duty toggle's OFF path, not
  `dispose`. Every toggle to online stacked one more listener, and each
  kept writing `latLng` and the stored address for the life of the
  isolate, page or no page. The subscription is now held
  (`_positionSub`), starting the lane again cancels the earlier listener
  first, and a shared `_stopTracking()` — the OFF path and `dispose` both
  call it — cancels the poll and the stream together.
* **`IS_DEMO` builds opened on the device's real position** rather than
  the seeded South African address: `_acquireLocation` asked the platform
  for a fix like any other build, wrote it over the stored address and
  animated the map there (an emulator's default Californian coordinate,
  an ocean away from every seeded job), and the on-duty lane did the same
  through its stream. `CourierLocationFix` now carries the gate
  (`pinnedBuild`, `AppConstants.isDemo`): a pinned build never touches
  the platform, `current()` answers with the stored address — else the
  seed's anchor — tagged `CourierLocationResult.pinned` so the page
  leaves storage alone and only moves the camera, and `getCurrentLocation`
  starts the routing poll but not the platform lane. The gate is
  injectable (`CourierLocationFix(pinned: ...)`) and unit-tested; nothing
  changes for a build without `IS_DEMO`.
* **Manifest**: 1.19.1 -> 1.19.3 (1.19.2 is the driver_profile tour-still
  release).

## 1.19.2

Tour: driver_profile step no longer captures a still; the users fragment's
users_profile owns the /profile still when both fragments are chained
(paas_driver run 33952132288 duplicate-still gate).

* `templates/tour/delivery.tour.yaml`: `driver_profile` keeps its
  `action: route` to /profile (the courier chapter still ends on the
  profile page) but is now `screenshot: false`. In paas_driver both the
  delivery and users fragments photograph /profile, and the assembler's
  duplicate-still gate (shared-workflows #486) fails the run when two
  captures are byte-identical (`driver_profile == users_profile`). The
  users fragment's still is load-bearing for other shells, so the
  delivery side yields.

## 1.19.1

Two crashes that stopped the paas_driver guided tour on the driver home
page (run 33911125552; phone leg 4/18 stills, tablet leg 6/18). Both are
plain bugs in the installed home template, no design change.

* **Map camera after the page is gone** (`_acquireLocation` /
  `_moveCamera`, `templates/pages/driver/home/home_page.dart`): the tour
  signs the demo courier in (landing on /home), walks the auth screens and
  routes to /home again, so the first HomePage is disposed with its
  location request still in flight. When the fix landed, the
  `GoogleMapController` it kept was non-null but its platform view was
  already torn down, and `animateCamera` threw
  `PlatformException(channel-error, ...MapsApi.animateCamera)` out of an
  un-awaited future, ending the test. The camera move now checks
  `mounted`, requires a controller, and catches `PlatformException`;
  `dispose` drops the controller reference.
* **Routing poll after dispose** (`getSetProgressLocation`): the
  10-second `Timer.periodic` started once the courier is online was only
  cancelled by the duty toggle's OFF path, never by leaving the page, so
  it fired `ref.read` on a disposed element ten seconds after the tour had
  routed on to /orders (`Bad state: Cannot use "ref" after the widget was
  disposed`). The page now cancels it in `dispose`, the callback returns
  (and cancels itself) when unmounted, and starting the lane again
  cancels any earlier poll instead of orphaning it.
* **Manifest**: 1.19.0 -> 1.19.1.

## 1.19.0

Design strip section 49, the last piece: **chip 301 — the driver root tab
set** (Home · Jobs · Route · Income · Profile) and **frame 49d's
"TODAY · SHIFT ENDED 17:04" stamp**. Approved by Ray 2026-08-31.

* **Chip 301 — the root tab set** (`DriverRootNav`, `DriverRootTab`,
  `lib/src/driver/presentation/home/driver_root_nav.dart`): the shared
  `FloatingBottomNav` pill, which every other driver page already mounts
  with `tabs: const []` ("the driver app composes no root tab set"), now
  carries a tab set for the first time. The installed home template
  mounts it the way its siblings mount the pill and maps each tab to an
  EXISTING route — Jobs → `OrdersRoute`, Route → `DriverRouteRoute`,
  Income → revenue's `DriverIncomeRoute`, Profile → `ProfileRoute`; Home
  is the page itself. Home is lit while the driver idles (49a/49d/49e)
  and Jobs while he is inside a job (49c). Active mark is the filled
  rectangle, as the frames draw it. No `tabletPlacement`: section 49 is
  phone-only and the nav inherits the fleet default (bottom pill).
* **Removed from home**: the two free-floating left-edge icon buttons
  (order history with a count badge, route) — both are tabs now and the
  frames draw no such buttons. The avatar (→ Profile) and the duty
  toggle stay where the driver's thumb expects them.
* **Sheets clear the pill**: `driverRootNavClearance()` is added to the
  bottom padding of the idle sheet, the job sheet and the parcel sheet
  so the last card / primary action is never buried under the nav.
* **Frame 49d — the SHIFT ENDED stamp** (`shift_stamp.dart`,
  `CourierStorage.setShiftEndedAt` / `getShiftEndedAt`): the frame
  flagged the time as unsourced (`setOnline` stores a bool only) and
  asked for "either a client-side local timestamp or a server field".
  This is the client-side one: the duty toggle's success path records
  the minute the driver went OFF duty beside the flag it already flips,
  and clears it when he comes back; the off-duty day strip (chip 931)
  reads it back as `TODAY · SHIFT ENDED HH:mm`. Never guessed: no stamp,
  or a stamp from an earlier day, and the strip says TODAY.
* **Manifest**: `jobs`, `route` and `shiftEnded` tr_keys (home / income /
  profile are base keys). 1.18.0 → 1.19.0.
* **Tests**: `test/driver_root_nav_test.dart` — five tabs in the drawn
  order, the lit tab follows the state, every tap reports its tab, the
  stamp only ever names today's shift.

## 1.18.2

Version moved to 1.18.2 so it does not collide with zones #94 (1.18.1).

The paas_driver guided tour aborted on every leg right after the driver
sign-in. Run `33783152823` (log lines 2384-2477) died three times on the
courier home with

```text
Unable to load asset: "assets/svg/cutter.svg".
The asset does not exist or has empty data.
#6      SvgLoader._load.<anonymous closure> (package:flutter_svg/src/loaders.dart:153:41)
```

* The courier home renders `SvgPicture.asset("assets/svg/cutter.svg")` in
  `templates/components/driver/orders_item.dart:294`,
  `templates/components/driver/order_item.dart:310` and
  `templates/pages/driver/push_order/push_order_screen.dart:112`, but the
  manifest's `app_assets` listed only `assets/svg/balance.svg` and
  `templates/assets/svg/` carried only `balance.svg`. The installer
  regenerates the shell pubspec's `sdk-app-assets` block from `app_assets`
  alone, so `cutter.svg` never reached the bundle even though paas_driver
  tracks the file at `assets/svg/cutter.svg` (paas_driver #77). In a real
  build the icon is missing; under `flutter_test` the load failure is an
  uncaught assertion and the tour ends there.
* `cutter.svg` is now a custodianship copy in `templates/assets/svg/`
  (byte-identical to paas_driver main), `app_assets` declares
  `assets/svg/cutter.svg`, and `asset_keys` gains `svgCutter` next to
  `svgBalance`. The three templates reference the path literally, so no
  Dart changes; paas_driver's tracked copy survives the already-present
  guard and only the pubspec declaration is new.

## 1.18.1

Ray's rule for demo builds: "demo in text or demo data is not needed". The
driver demo seed (`DemoDeliverySeed`, `--dart-define=IS_DEMO=true`) rendered
"Demo Diner", "Sample Spaza", "1 Placeholder Plaza, Demoville", "Thandi
Demo", "Sipho Example", "Placeholder Pizza (Large)", "DRS-DEMO-0001",
"Demo Motors" / "DEMO 123 GP" and the bank-deposit sheet's "Demo
Operations" / "Demo Bank" on every tour screen. Every rendered string now
reads like real (still invented) South African data; ids, uuids, keys and
handles are unchanged.

* **Shops**: "Corner Kitchen", 42 Marula Avenue, Sandton (the same seller
  the commerce fixtures use) and "Mama Thembi's Spaza", 7 Vilakazi Street,
  Orlando West, Soweto, each with a real-sounding one-line description
  instead of "Fictional demo merchant — not a real business."
* **Customers**: Thandi Nkosi, Sipho Dlamini, Lerato Mahlangu with
  `@rokct.ai` mailboxes instead of `@example.com`; parcel sender/recipient
  names follow.
* **Products**: Sparkling Lemonade 500 ml, Chicken Mayo Sandwich, Orange
  Juice 1 L, Margherita Pizza (Large), Weekly Groceries Box, Breakfast
  Basket, Dinner for Two.
* **Addresses**: 12 Cradock Avenue, Rosebank; 34 Jan Smuts Avenue,
  Rosebank; 56 Rivonia Road, Sandton; 78 Grayston Drive, Sandton (orders,
  parcels and route stop labels all agree).
* **Notes**: "Gate code 1234, call on arrival.", "Signed contracts, keep
  flat.", "Birthday gift, handle with care."; the transaction note is
  "Order payment".
* **Dispatch route**: `DR-0001` / `DRS-0001` (the DEMO segment dropped),
  labels rebuilt from the new names, notes "Morning dispatch route, four
  stops".
* **Courier**: Dumi Khumalo, `dumi.khumalo@rokct.ai`, on a Honda Ace 125
  registered KLM 482 GP.
* **Bank deposit** (`DemoDriverDepositRepository`): beneficiary "Rokct
  Operations" at "Standard Bank". The `DEMO-DEP-*` record ids only ever
  reach widget `Key`s, never text, so they stay.

`test/demo_driver_details_test.dart` follows the vehicle fixture. No Dart
toolchain was available where this change was made, so the tests were
hand-updated and not run.

## 1.18.0

Design strip frames 49g, 49h and 49i — the driver's bank-deposit route.
A driver whose wallet went negative (cash docked at Delivered) can now
pay the tenant back from the app: choose a method, pay into the tenant's
account, photograph the slip, send it for a person to approve, and watch
where it stands. Nothing moves in the wallet until a manager approves —
the balance on every one of these screens is the ledger's word, never
netted against the pending amount. No deadline, due date or "deposit
before your next shift" appears anywhere (nothing in the fleet backs a
deposit obligation).

* **49g — method chooser** (`DepositMethodSheet`,
  `lib/src/driver/presentation/deposit/deposit_method_sheet.dart`): the
  wallet stated as a sentence, then Card (wallet_sdk's `/wallet-topup`,
  pushed by path with an on-failure line because paas_driver composes no
  wallet_sdk) and Bank deposit (inert with a line when the tenant is not
  accepting deposits — chip 975 is read BEFORE the sheet opens).
* **49h — capture** (`BankDepositSheet`, `bank_deposit_sheet.dart`): the
  beneficiary block with the account masked on screen and copied in full
  (chip 975), the amount on chip 390 (MoneyKeypad, prefilled with what he
  owes as a suggestion), the reference generated FOR him from his initials
  and the minute so he can write it on the slip (chip 977), the slip from
  camera or library (chip 976), and Send for approval (978), inert while a
  send is in flight.
* **49i — status plane** (`DriverDepositStatusPlane`,
  `deposit_status_page.dart`, routed as `/driver-deposits` through the
  installed `templates/pages/driver/deposits/deposits_page.dart`;
  `?choose=1` opens the chooser over it): balance head with the
  "unchanged until approved" line while a request is live (971), the live
  request (979), the Submitted · Under review · Approved trail (980), his
  earlier deposits with a refusal's reason under a rejected row (982/981),
  an explainer of why the wait is a person's check, and chip 347's back
  pill.
* **Wiring**: the home wallet card's Top up (chip 970) now opens the
  chooser (`DriverDepositFlow.openChooser`) instead of the income page;
  Open wallet is unchanged.
* **Data**: `DriverDepositRepositoryFacade` / `DriverDepositRepository`
  (`api.wallet.get_deposit_destination`, `api.wallet.submit_deposit_request`,
  `api.wallet.list_deposit_requests`, `api.payment.get_wallet_balance` over
  the platform gateway; the slip goes up through base's multipart gallery
  seam and only its URL rides the envelope), `DemoDriverDepositRepository`
  for the demo compose, `DepositNotifier` / `depositProvider`, and the
  typed rows in `deposit_request.dart`. Registered by
  `DriverDeliveryDependencies.register`.
* Requires the wallet backend that carries `Wallet Deposit Request`
  (RokctAI/pay, `{app_name}.api.wallet.*`); see
  `_comment_requires_deposits` in the manifest. Guarded by
  `test/deposit_repository_gateway_test.dart`,
  `test/deposit_grammar_test.dart` and `test/deposit_screens_test.dart`.

## 1.17.4

Version moved to 1.17.4 so it does not collide with zones #91 (1.17.3).

A driver who has no location permission now gets a working home page
instead of an unhandled `PermissionDeniedException`.

* The driver home page's location handling moves out of the template into
  `CourierLocationFix` / `CourierLocationNotice`
  (`lib/src/driver/infrastructure/services/courier_location_fix.dart`),
  where it can be tested. paas_driver guided tour `33623262696` reached
  `driver_home` and died on it:

  ```text
  The following PermissionDeniedException was thrown running a test:
  User denied permissions to access the device's location.
  #0  GeolocatorAndroid.getCurrentPosition (...:140:7)
  #1  _HomePageState.getMyLocation (.../home/home_page.dart:232:19)
  ```

  Frame #1 is the `else` arm of `getMyLocation()`, the one that runs when
  `check` is not `LocationPermission.denied`. On the boot path `check` was
  still `null` — `initState` fires `checkPermission()` and `getMyLocation()`
  without awaiting either — so `getMyLocation` skipped both denial branches
  and called `getCurrentPosition()` having asked the OS for nothing. Android
  refused the call outright (the tour's logcat carries no
  `GrantPermissionsActivity` and no `ACCESS_*_LOCATION` request against
  `app.juvo.driver` at all) and the exception escaped an un-awaited future,
  where nothing could catch it.
* `CourierLocationFix.current()` never throws. It establishes the permission
  state first and asks once, answers `deniedForever` and `denied` without
  pointlessly calling for a fix, and catches `PermissionDeniedException`,
  `LocationServiceDisabledException` and anything else around
  `getCurrentPosition()` — the platform can refuse the call even when the
  state read said otherwise, which is precisely what the tour's emulator
  did, so no amount of state checking replaces the catch. Every refusal
  comes back as a `CourierLocationResult` carrying the verbatim platform
  text.
* The refusal is reported, never swallowed. `CourierLocationNotice.show()`
  routes it through base_sdk's `ErrorPresenter.showTechnical` — the fleet
  split of decision-log entry 56: the driver sees one friendly translated
  line (`TrKeys.agreeLocation`, the same line base_sdk's `LocationService`
  shows) and the `PermissionDeniedException` text, which is diagnostic
  detail and not copy written for a driver, rides `TelemetryClient` to
  admins. `CourierLocationNotice.report()` is the telemetry-only form for a
  caller whose page is already gone.
* The home page keeps rendering throughout: `latLng` already falls back to
  the last saved address and then the demo pin, so without a fix the map
  simply stays there and the "my location" button remains a way forward.
  The two un-awaited `initState` calls now share one in-flight future, so
  the driver is asked for permission once instead of by two callers racing
  the platform channel, and the camera move became `googleMapController?.`
  — a fix that lands before `onMapCreated` must not throw out of that same
  un-awaited future either.
* The on-duty tracking lane (`getCurrentLocation`) carried the same hazard
  in `.then(...)` and `.listen(...)`; both now route a refusal to telemetry
  and produce nothing, rather than raising an unhandled async error.
* `test/driver_location_permission_test.dart` pins all of it: no refusal at
  any permission state escapes as an exception, a granted fix still comes
  through untouched, the friendly line is what reaches the screen, the
  exception text is what reaches telemetry, and neither swaps places.

## 1.17.3

Version moved to 1.17.3 so it does not collide with zones #90 (1.17.2).

Dart SDK fix-wave 2026-09-02 (frappe + dart halves; Next.js deferred).

* `DeliveryPointsRepository.getDeliveryPoints` (customer nearest pickup
  points) is repointed off the dead direct
  `/api/method/paas.doctype.delivery_point.delivery_point.get_nearest_delivery_points`
  GET (a dotted name registered in no manifest - a silent 404 behind the
  spinner) onto the universal platform gateway as
  `api.delivery.get_nearest_delivery_points`. The alias is added to
  `delivery/frappe/manifest.json` in the same change, targeting the
  existing `Delivery Point` doctype def, so the Dart half stays answered
  by this SDK's own frappe half (merchants' `api.shop` twin would have
  crossed SDK lines). The def gains `allow_guest=True` like its
  `get_delivery_points` / `get_delivery_point` siblings because the
  repository calls with a guest client. `getAllDeliveryPoints` unchanged.
* `CourierParcelRepository.getActiveOrders` / `getHistoryOrders` (driver
  parcel tabs) are repointed off the Laravel-era
  `/api/v1/dashboard/deliveryman/parcel-orders/paginate` GET (no Frappe
  router rule serves that prefix - every tab 404ed) onto the gateway as
  `api.delivery_man.get_deliveryman_parcel_orders` with
  `limit_start` / `limit_page_length`. That def lists the courier's own
  parcels newest first and takes no status or date filter (a server-side
  kwarg is a pending owner decision), so the accepted/ready/on-a-way vs
  delivered split and the history date window are applied client-side
  per fetched page, with a 50-row window so a page of closed parcels
  cannot read as "no active parcels". Rows are `frappe.get_list` dicts
  keyed by docname; the docname is mirrored under `id` for base_sdk's
  `ParcelOrder`.
  * `getAvailableOrders` is deliberately NOT repointed: the only driver
    parcel list on the server filters `deliveryman == session user`, so it
    cannot answer "parcels with no courier yet" - routing it there would
    show the courier's own ready parcels as available, wrong data
    silently. It keeps failing visibly (flag, never delete) until an
    unassigned-parcels def exists. `showParcel` likewise stays: there is
    no driver-scoped single-parcel def (`api.parcel.get_user_parcel_order`
    is customer-scoped). Both are listed in the fix-wave report.
  * `getDeliveryVehicleTypes` (`/api/v1/rest/delivery-vehicle-types`) stays
    as-is: the only server read is admin-gated
    (`api.admin_logistics.get_delivery_vehicle_types`); a driver-readable
    def needs an owner decision.
* Hygiene: the `/* ... */`-commented legacy copy of `BecomeDriverPage`
  (host `package:driver/...` imports, the missing
  `../../../../application/providers.dart`) at the top of
  `lib/src/common/presentation/pages/become_driver/become_driver.dart` is
  removed - the live page below it, and the driver `/become-driver` route
  (which imports the `templates/pages/driver/become_driver/` copy), are
  untouched. The commented-out `_notifications` block in
  `templates/pages/driver/profile/profile_page.dart` that referenced a
  non-existent `ListNotificationRoute` is removed; the live call already
  uses `NotificationListRoute`.
* Tests: `test/delivery_points_repository_test.dart` and
  `test/parcel_repository_gateway_test.dart` pin the cmd, payload keys,
  auth flag, page-to-offset arithmetic and the client-side status/date
  split through a recording `HttpService` double
  (`test/support/recording_http_service.dart`).
  `frappe/tests/test_manifest_whitelist_aliases.py` resolves every tenant
  alias in `delivery/frappe/manifest.json` to a `@frappe.whitelist()`
  def with `ast` (bench-free) and pins the guest flag on the new alias.
* Patch bump: manifest 1.17.1 -> 1.17.3 (1.17.2 is zones #90), pubspec
  1.3.0 -> 1.3.1. (The 1.17.0 / 1.17.1 manifest bumps landed without a
  CHANGELOG heading; see the git log for those two.)

## 1.17.2

* Fix the driver home sheet's layout contract. Every `paas_driver`
  guided-tour run died on the first frame of `driver_home` with
  `BoxConstraints forces an infinite width` — `BoxConstraints(w=Infinity,
  0.0<=h<=Infinity)` — thrown by the `Column` in the installed
  `lib/presentation/pages/home/bottom_sheet_screen.dart`, and the
  cascading `RenderBox was not laid out` on `home_page.dart`'s `Stack`
  took the whole page with it. The run captured 4 of 18 screenshots on
  both the phone and the tablet leg and never reached `TOUR_COMPLETE`.
  * `BottomSheetScreen.build` returns an `AnimatedPositioned` that pins
    `bottom` and nothing else. A `Stack` child positioned on one axis
    only is laid out with `BoxConstraints(unconstrained)`, so the sheet
    has always been horizontally unbounded — survivable while its child
    was a single `Container` asking for `MediaQuery.sizeOf(context)
    .width`, which sizes itself.
  * 1.15.0's weather banner wrapped that container in
    `Column(crossAxisAlignment: CrossAxisAlignment.stretch)`. Stretch
    hands every child `minWidth == maxWidth == constraints.maxWidth`,
    and under an unbounded parent that is `w=Infinity` — a tight
    infinite constraint, which `RenderObject.layout` refuses. The
    banner's `Padding` was simply the first child in line.
  * The fix is `left: 0, right: 0` on the `AnimatedPositioned`: the
    column is now bounded by the stack, which is the width this sheet
    already drew at, so stretch means "as wide as the sheet". No widget
    was removed, no state branch changed, and the sheet renders exactly
    as before.
  * `test/driver_home_sheet_layout_test.dart` pumps the real template as
    a direct `Stack` child under a `Scaffold` body — on duty, off duty
    and tucked away — and fails on any exception, reproducing the tour's
    assert verbatim without the fix.

## 1.16.0

* Fix the driver-role DI hook that was never declared. `paas_driver`'s
  courier home page crashed on its FIRST build with `Bad state: GetIt:
  Object/factory with type CourierOrdersRepositoryFacade is not
  registered inside GetIt.` — every driver build, release and demo
  alike, not just the guided tour.
  * `DriverDeliveryDependencies.register` (`lib/src/driver/di/
    driver_delivery_di.dart`) is what registers the four courier facades
    — `CourierOrdersRepositoryFacade`, `CourierParcelRepositoryFacade`,
    `CourierRepositoryFacade`, `CourierRouteRepositoryFacade` — plus
    `HttpService` and the `CourierStorage` pre-warm. It is deliberately
    kept OUT of the barrel (a customer app's cache has `lib/src/driver/`
    stripped), so the common `DeliverySdkDependencies.register` cannot
    call it; it only ever registers `DeliveryPointsRepositoryFacade`.
  * Before driver migration M4 the host called it from its own tracked
    `dependency_manager.dart`. M4 untracked `lib/` wholesale and carried
    the splash-preserve and workmanager lines across into this manifest's
    `boot_hooks`, but no `di_hooks` entry was ever declared for the
    courier DI — so from M4 onward `register()` simply never ran at boot.
    The only surviving caller was the lazy `isRegistered` fallback inside
    `CourierVehicleDetailsAdapter` in `templates/adapters/driver/
    delivery_adapters.dart`, which fires solely on the post-register
    vehicle-details step and so never covered the home page.
  * The throw is eager, not incidental: `order_provider.dart` builds
    `OrderNotifier(orderRepository)` at provider construction, and the
    home page's default no-active-order branch renders
    `BottomSheetScreen` immediately.
  * The fix is one added `di_hooks` entry in `app_type.driver`
    (`delivery-driver-role-di`, order 10), the exact mirror of
    `revenue_sdk`'s `revenue-driver-role-di`. Direct `src/` import by
    design, like that one; `register()` is `isRegistered`-guarded
    internally, so a hand-wired host that still calls it double-boots
    safely. Order 10 sits ahead of `revenue_sdk`'s 12 and `zones_sdk`'s
    30 and collides with nothing in the driver compose — `orders_sdk`'s
    order-10 hook is manager-only.
  * Pure addition: no registration, guard, call site or UI surface was
    removed, and `app_type` has only a `driver` block, so customer builds
    composing `delivery_sdk` are untouched.

## 1.15.0

* Design strip section 49 — the driver's home screen, frames **49a**
  (on duty, nothing assigned), **49d** (off duty), **49e** (the 360
  fold) and **49m** (the wallet floor). All four are states of one
  composition, which is why they land together.
  * **What came out of `bottom_sheet_screen.dart`**: three hard-coded
    stock photographs on a 186.h horizontal `ListView`
    (deliveryhero.com, ctfassets.net and unsplash URLs baked into the
    source), the "Juvo benefit" promo tile, and a Balance tile reading a
    CACHED `LocalStorage.getUser()?.wallet?.price` whose tap handler had
    been commented out since it was written.
  * **931** — `DriverDayStrip`: earned / delivered / last fee, from
    `get_deliveryman_order_report` with today on both bounds. Driver home
    never called that endpoint; adopting it is a client change, not a new
    endpoint.
  * **932** — `CashOnHandCard`: the one number a driver could not see and
    most needs to. `settle_order` credits his fee AND debits his wallet
    by the gross cash he is carrying, so the old Balance tile was already
    net of money in his pocket with nothing explaining the gap. The
    wording is the wording frame 49d was REJECTED and redrawn for: "Cash
    on hand" / "docked from your wallet", never "Still to bank" /
    "deposit before your next shift" — no deposit doctype, due date or
    banking step exists anywhere in the fleet to back that claim.
  * **933/934** — `AvailableWorkQueue`: the offer queue, from
    `getAvailableOrders`, which was implemented and simply unconsumed by
    this screen. "first to claim" is a statement about the mechanism —
    `attach_order_to_me` succeeds only while `deliveryman` is empty, so
    two drivers tapping Claim is a race one of them loses, and the header
    says so before the tap. The card names a SUBURB and never a person,
    because `serialize_deliveryman_order` emits no user block at all.
  * **942** — the off-duty veil (`home_page.dart`): the map desaturated
    and dimmed and the zone outline drained to grey. Honest about what
    stopped — with `getOnline()` false the periodic `fetchBackground`
    task is cancelled and the 10-second routing poll never starts, so the
    map genuinely is no longer live.
  * **945/970** — `OffDutyRestCard` and `WalletPositionCard`: what
    replaces the carousel when he is not working, plus his wallet
    position stated as a SENTENCE rather than a signed number ("You owe
    R 1,240.00", not "−1,240"), naming the cause in his own terms and
    carrying the exit. It states no deadline, no deposit and no
    settlement obligation, because none exist.
  * **990/991** — `WorkPausedGate`: the screen half of the wallet floor
    shipped in zones#77. The guard already refuses work past the
    allowance but can only speak at accept time and, by design, its error
    carries no financial detail; the driver had no way to find out except
    by tapping Claim. The gate leads with the way out, states the
    operator's limit, and says that jobs already in hand are untouched —
    all true of the guard, which reads nothing on the collection path.
  * **49e, the fold** — a RE-LAYOUT, not a scale-down: at 360 the day
    strip becomes a headline figure with the two supporting numbers
    inline under a full-width rule, rather than three columns shrunk by
    `.w` until they collide. The cash card holds full weight; the number
    a driver is personally liable for does not get to be what degrades.
* **Backend, additive.** `get_deliveryman_order_report` gains
  `last_delivered_fee`, `cash_on_hand` and `cash_order_count`, all
  derived in the pass it already makes over rows it already reads;
  `_delivered_fields` asks for `cod_collected_amount` only on a site
  whose meta has it, so an unmigrated site reports zero rather than
  raising. New whitelisted `get_deliveryman_work_status` returns
  `{allowance, balance, owing, can_take_work}` through the SAME
  `resolve_deliveryman_wallet_allowance` and the SAME epsilon comparison
  the guard uses, so the gate on screen can never disagree with the guard
  that actually refuses the work. No policy is added anywhere.
* **Flagged, drawn on the frames, and deliberately NOT built** because
  nothing sources them: frame 49d's "SHIFT ENDED 17:04" (nothing records
  when duty was toggled — `setOnline` stores no timestamp), chip 934's
  customer name (no user block in the serializer) and chip 940's zone
  badge (needs the driver's live position plumbed into the sheet plus a
  point-in-polygon test). The day strip's `heading` parameter is where a
  real shift timestamp would land.

## 1.14.0

* Design strip section 49, frames **49b** and **49c** — the two driver
  surfaces that describe a job in progress. Both are draw-only: no
  endpoint, no notifier and no navigation changed in either.
  * **49b — the push offer, redrawn as a DECISION.**
    `push_order_screen.dart` was still the white upstream card
    (`AppStyle.white` at the panel, the ring collar and both avatar
    wells) — the last white surface on the driver's decision path, and
    the one screen he reads under time pressure. It now carries the
    fleet's dark tokens (`cardDark` / `cardDarkAlt` / `strokeDark`), the
    same set `CashCollectionSheet` adopted in 1.13.0, so the offer and
    the money step it leads to read as one app.
    * `PushOfferCountdown` — the ring, in a collar that is the sheet's
      own surface rather than a white disc floating over it, so the
      straddle reads. It owns NO clock: the page still computes the
      percent from the shipped `timerText` over
      `CourierHelpers.getAppDeliveryTime()` and hands it in. An
      out-of-range percent is clamped rather than thrown. Its track and
      progress arc move off a raw hex (`Color(0xFFF26110)`) and
      `shimmerBase` onto `AppStyle.primary` / `strokeDark`, so the ring
      re-brands with the composed app's palette like every other
      surface.
    * `PushOfferTimerNote` — the one honest line the frame asks for. The
      ring looks like a hold on the job. It is not: it is the OFFER
      expiring, and another driver can take the work while it counts.
      Nothing in the shipped screen said so.
    * `PushOfferLegs` — the two legs NAMED. The shipped layout already
      drew shop, two dots, then customer, and never said which end was
      which; PICKUP and DROP-OFF are the two things being decided
      about. Same fields, same payload, nothing added or dropped.
    * Untouched on purpose: the timer maths, the `ref.listen`-on-
      `isTimeOut` pop, `goMarket`, `getRoutingAll`, both buttons and the
      COD line.
  * **49c — the job rail.** `delivery_bottom_sheet.dart` told the driver
    where he was in the job with exactly one thing: the caption on the
    primary button. `DeliveryStatusRail` draws the arc instead —
    Accepted, At shop, On a Way, Delivered.
    * The rail is DERIVED and invents nothing. The Order doctype carries
      no "at shop" status and this does not pretend it does: the second
      node is earned at the `completeCheckout` confirmation, which is
      the same local transition that already swaps the button's
      caption. `DeliveryStatusRail.stageFor` is the whole derivation and
      it is pure, so the reading is under test without a notifier.
    * No new state, no new call: the server `status` already on the
      sheet plus the two live flags `HomeState` already keeps.
  * Six new driver `tr_keys`: accepted, atShop, onAWay, delivered,
    dropOff, offerCountdownNotAHold. `TrKeys.pickup` is base's own.
  * `cached_network_image` is now a declared dependency (49b's leg strip
    draws the shop and recipient avatars from `lib/`; it was previously
    reached transitively through base_sdk) — same reason `auto_route`
    was declared in 1.13.0.
  * Both widgets live in `lib/` rather than in the installed template,
    which puts them under CI: `templates/**` is excluded from analysis
    fleet-wide.
  * FOLLOW-UP, deliberately out of scope and unchanged by this release:
    this package has no `tool/inject_tr_keys.dart`, so a STANDALONE
    `flutter test` run fails to load every suite that touches a
    manifest-declared key until the resolved `base_sdk` checkout has
    the manifest's `tr_keys` injected by hand. merchants_sdk ships that
    harness tool; delivery_sdk does not.

## 1.13.0

* Gate 3 of design strip section 45 — the deliveryman's cash step
  (frame 45d, chips 844/845/846, canonical 390). The cash-collection
  dialog was a WHITE alert dialog driving the OS keyboard
  (`AppStyle.white`, `AppStyle.black` buttons, an
  `UnderlinedBorderTextField` on `numberWithOptions(decimal: true)`) —
  the last money-entry surface in the fleet not on chip 390, on the one
  screen where a driver is one-handed in the sun.
  * **844** — `CashCollectionSheet` (`lib/src/driver/presentation/
    widgets/cash_collection_sheet.dart`): a dark bottom sheet in the
    fleet language — drag handle, order header, the shipped
    Cash-to-collect card, the amount question (the same
    `TrKeys.howMuchCashReceived` string), a NON-FOCUSABLE amount
    read-out, base_sdk's `MoneyKeypad` in place of the text field, then
    Confirm / Record as credit. Living in `lib/` rather than in the
    installed template puts the whole surface under CI, which excludes
    `templates/**` fleet-wide.
  * **845** — the "Count it" step: a small primary-tinted chip beside
    the read-out that opens `/calc?pick=true` and drops the
    calculator's total into the entry. Navigation is BY ROUTE PATH, so
    delivery_sdk still never imports calc_sdk (ADR-005), and a
    composition on a calc_sdk older than 1.1.0 simply gets null back
    and the driver keeps typing.
  * **846** — the delta line: red-washed while the count is short,
    green once it is exact or over. DERIVED in the widget from the
    `order.totalPrice` already on the sheet minus what is typed — the
    server stays the authority on the expected amount.
  * Behaviour around it is untouched: the same
    `confirmCodCollection` -> `confirm_cod_collection {order_id,
    amount_received}` and, gated on `can_convert_cod_to_credit`, the
    same `convertCodToCredit` -> `convert_cod_to_credit`, with the same
    success paths into `_finishDelivery`.
  * `auto_route` is now a declared dependency (route-path navigation
    from `lib/`; it was previously reached transitively through
    base_sdk). Four new driver `tr_keys`: countIt, shortOf,
    overExpected, amountMatchesExpected.
  * FOLLOW-UP, deliberately out of scope: the `RateCustomer` sheet that
    follows this one is still `isDarkMode: false`, and the cancel
    dialog is still a white alert — the same light-surface debt,
    flagged on frame 45d and left alone here.

## 1.12.0

* Floating-nav back conversion (approved design strip section 12, "no
  double back buttons" — base_sdk 1.39.0 / core#125): the six driver
  template pages (orders, parcels, order_history, parcel_history, route,
  profile) plus the common DeliveryPage and BecomeDriverPage replace
  their standalone `PopButton` with the shared `FloatingBottomNav`
  carrying only the leading back segment — one back per screen.
  Back-only (empty tab list): the driver app composes no root tab set,
  and the customer-app pushed routes cannot reach the host's root tabs
  from this SDK. Surviving bottom actions (the history pages' filter
  button, the driver profile's online-helper button) keep their spot —
  the filter stays right-edge, the helper rides in the same bottom
  overlay above the pill.

## 1.11.0

* Driver repoint wave (client side of zones#68 / Users#64): the last dead
  Laravel `/api/v1/dashboard/*` calls in the driver repositories now go
  through the universal platform gateway to whitelisted Frappe defs.
  * `orders_repository`: getAvailableOrders ->
    `api.delivery_man.get_available_orders`; showOrders ->
    `api.delivery_man.get_deliveryman_order_details`; addReview ->
    `api.delivery_man.add_deliveryman_order_review`; getHistoryOrders /
    fetchCurrentOrder -> `api.driver_order.get_driver_orders_paginate`
    (statuses + the new date_from/date_to bounds).
  * `courier_repository`: getDriverDetails ->
    `api.delivery_man.get_deliveryman_settings` with a client-side fold
    of the Deliveryman Profile map into the legacy `DeliveryResponse`
    (car_model/car_number/vehicle_image -> model/number/galleries[0]);
    editCarInfo -> `api.delivery_man.update_deliveryman_settings`;
    getDeliveryZone -> `api.delivery_man.get_deliveryman_zone_polygon`;
    updateGeneralInfo -> Users' `api.user.update_profile` (+ a separate
    `api.user.update_password` call when a password change rides along);
    createCarInfo -> `api.user.create_request_model`; getRequestModel ->
    `api.user.get_user_request_models` with never-throw row
    normalization (JSON-string `data` decoded, hash-string ids dropped
    from the legacy int fields).
  * getDeliveryVehicleTypes still speaks its legacy path (server-side
    whitelist pending; tracked as a follow-up).

## 1.10.1

* FIXED Windows driver build dying before its first frame: the
  `delivery-driver-courier-location-workmanager` boot hook ran an
  unguarded `await Workmanager().initialize(callbackDispatcher);` in the
  composed `main()` before `runApp`. workmanager only ships Android/iOS
  implementations, so on a composed Windows exe the call threw
  "No implementation found for workmanager on this platform" and the app
  exited with no window (taskbar icon flash only). The hook body is now
  wrapped in the fleet boot-hook guard idiom (Android/iOS platform
  allowlist + fail-open try/catch with a debugPrint, same shape as
  comms' firebase-fcm boot hook) - desktop and web skip the courier
  background tracker, which they never supported anyway. No behavior
  change on Android/iOS.

## 1.10.0

* Driver order ids migrated int -> String (the fleet-wide docname
  migration's last straggler; the customer path was already done).
  Order docnames are Frappe default hash strings (the commerce Order
  doctype has no autoname), so the driver flavor's `int? orderId`
  surface could only ever address numerically-named orders:
  * `OrderDetailData.id`, `Details.orderId` and `PushModel.orderId` are
    now `String?`; `fromJson` prefers the always-present `name` key and
    falls back to the legacy numeric `id` for older payloads.
  * `CourierOrdersRepositoryFacade` / `CourierParcelRepositoryFacade`
    and their HTTP + demo implementations now take String order/parcel
    ids throughout (base_sdk's `ParcelOrder.id` was already a String —
    the parcel templates were round-tripping it through `int.tryParse`,
    which nulled out every hash docname).
  * FIXED silent delivered no-op: `deliveredFinish` (and the parcel
    twin) used to send `orderId ?? 0` — on a hash docname the serializer
    emits `id: null`, so the driver marked the order delivered while the
    backend updated nothing. A null id now aborts with a logged error
    instead of sending 0, and the delivered status update's result is
    checked, surfacing backend failures to the courier.
  * Wire-compatible: the backend endpoints are untyped and
    `serialize_deliveryman_order` already always emits `name` (its
    numeric-only legacy `id` emission is kept for old builds) — no
    frappe changes.
  * Demo seed order ids became strings ("900001"), matching real
    docnames end-to-end in demo mode.

## 1.9.2

* Driver ID verification for 18+ orders (`contains_adult_items`, the
  additive flag the commerce module stamps on orders with adult
  products):
  * `OrderDetailData` gains `containsAdultItems` (backend key
    `contains_adult_items`, absent-when-false, defaults to false), so
    old payloads keep parsing unchanged.
  * Upfront notice: the driver `OrderItem` component - rendered on the
    order card and in the delivery bottom sheet - shows an
    "ID required, recipient must be 18+" banner on flagged orders, so
    the courier knows BEFORE arriving at the customer.
  * Completion gate: every delivered path (plain, cash collection,
    record-as-credit) now funnels through a required
    "Check recipient's ID: 18 or older?" confirm dialog on flagged
    orders (cash-collection dialog precedent); only on confirm does
    `deliveredFinish` run, threading `recipient_age_verified: true`
    through `updateOrder` into the gateway payload. Only the yes/no
    confirmation travels - no ID image or document data is ever
    captured or stored.
  * Backend counterpart: map's `update_driver_order_status` accepts the
    OPTIONAL `recipient_age_verified` param and refuses to complete a
    flagged order without it (`AGE_VERIFICATION_REQUIRED`); delivery's
    `serialize_deliveryman_order` emits the additive
    `contains_adult_items` key (weather_notice absent-when-false
    precedent). Old driver builds keep working for all non-adult orders;
    flagged orders require a recomposed app - intended enforcement.
  * New driver tr_keys: `idRequired18Plus`, `checkRecipientId18Plus`.

## 1.8.0

* Courier home: severe-weather heads-up banner. The home bottom sheet
  (`templates/pages/driver/home/bottom_sheet_screen.dart`) now renders
  weather_sdk's `weatherWarningsBanner` through base_sdk's
  `EmbeddedWidgets.I` seam (ADR-005 - no weather_sdk import), docked just
  above the fixed-height sheet card so a variable-height notice can never
  overflow it.
  * Fail-closed by construction: the seam call is dispatched dynamically
    inside a try/catch because weather_sdk is optional in courier
    compositions - without it the host's `EmbeddedWidgets` has no
    `weatherWarningsBanner` implementation (base_sdk's interface does not
    declare the method either, so a static call would not even compile)
    and `noSuchMethod` throws; the guard turns that into
    `SizedBox.shrink()`, so the courier home renders nothing extra and
    never crashes. When weather_sdk IS composed, the banner itself renders
    nothing unless there is an active notice.
  * The banner resolves the courier's own position via the
    `WeatherSdkConfig.locationResolver` wired by weather_sdk 1.4.0's new
    driver-flavor template (base_sdk's selected-address slot, which
    `CourierStorage.saveSelectedLocation` keeps at the courier's live map
    position).

## 1.7.2

* Repointed the driver repositories' remaining legacy
  `/api/v1/dashboard/*` call sites that have a real Frappe equivalent to
  the versioned method surface:
  * orders repository: `setCurrentOrder`, `uploadImage` and `setOrder`
    (attach) now go through the universal platform gateway to the map
    module's whitelisted driver_order defs
    (`api.driver_order.set_current_order` / `.upload_order_image` /
    `.attach_order_to_me` — the map manifest registers those alias keys
    in this wave); `cancelOrder` goes through the gateway to the
    registered `api.driver_order.update_driver_order_status` (the alias
    1.7.1 added), same as its sibling `updateOrder`.
    `setOrder` answers an empty `OrderDetailModel` on success (the def's
    raw doc dict is not OrderDetailData-shaped and the only caller
    ignores it); `cancelOrder`'s legacy `note` is not persisted (the def
    takes no note kwarg — known gap).
  * parcel repository: `setCurrentOrder`, `addReviewParcel` and
    `setParcel` (attach) now go through the universal platform gateway
    to the delivery module's whitelisted driver_parcel defs
    (`api.driver_parcel.set_current_parcel_order` /
    `.add_parcel_order_review` / `.attach_parcel_order_to_me` — alias
    keys the delivery manifest registers in this wave).
  * courier repository: `setOnline` goes through the universal platform
    gateway to the registered `api.delivery_man.
    update_deliveryman_settings` method, expressing the legacy
    server-side toggle as the explicit desired value from the same
    `CourierStorage` cache its caller flips on success.
* Sites with NO registered Frappe equivalent or a genuine payload/shape
  mismatch were deliberately left on their (dead) legacy paths and are
  listed as decision items in zones PR #30: available/history/current
  order+parcel lists, single order/parcel show, order review,
  deliveryman settings (get + vehicle update), profile update,
  request-models (get + create) and the courier delivery-zone polygon
  read/write.

## 1.7.1

* Routed every driver call site added in the 1.6.0 (COD) and 1.7.0
  (routing) waves through base_sdk's universal platform gateway
  (`PlatformGateway`, per the 2026-08-15 fleet rule): the old direct
  `/api/method/paas.api.*` dotted paths become prefix-free gateway cmds
  (`api.driver_order.*`, `api.driver_parcel.*`, `api.dispatch_route.*`,
  `api.delivery_man.get_deliveryman_settings`, `api.driver.update_location`)
  mirroring the owning modules' `manifest.json` whitelisted-method keys.
  GET-style reads (`get_driver_orders_paginate`, `get_driver_route`,
  `get_my_dispatch_route`, `get_deliveryman_settings`) become gateway
  POSTs. The Workmanager background-isolate location report builds the
  same gateway request by hand (no DI in that isolate) against
  `kPlatformGatewayPath`. Registered the two whitelisted-method manifest
  keys the gateway needs to dispatch the status updates
  (`api.driver_order.update_driver_order_status` in map,
  `api.driver_parcel.update_driver_parcel_order_status` in delivery) —
  they were only reachable by their direct composed dotted paths before.
  Pre-existing legacy `/api/v1/*` calls are untouched.

## 1.7.0

* Driver route optimization wave:
  * New "My Route" page (`/driver-route`, launched from a route button on
    the courier home map): numbered, server-ordered stop cards — label,
    stop type, leg distance, per-stop quantity+unit, "Cash to collect"
    chip — with the next pending stop highlighted; tapping a stop hands
    off to `map_launcher` (existing MapsList sheet). The backend
    (`get_driver_route`) is authoritative for ordering: greedy
    nearest-next from the driver's position, pickups before their own
    drop-offs, coordinate-less stops flagged at the tail.
  * Admin-composed Dispatch Routes (Pickup or Delivery mode, per-stop
    quantities — the water-run case) surface on the same page via
    `get_my_dispatch_route`; dispatch stops carry Done / Skip actions
    (`complete_dispatch_stop`) and the list re-fetches (and re-orders)
    after every completion.
  * Rewired `getActiveOrders` from the dead legacy
    `/api/v1/dashboard/deliveryman/orders/paginate` path to the working
    `get_driver_orders_paginate` Frappe endpoint (now returning
    data+meta with parsed coordinates, nested shop and payment tag);
    `OrderDetailData.id` parses tolerantly since Frappe names are
    strings.
  * Rewired courier location reporting (10-minute Workmanager background
    task + foreground `setCurrentLocation`) from the dead legacy
    `/api/v1/dashboard/deliveryman/settings/location` path to
    `paas.api.driver.driver.update_location` with
    `{latitude, longitude}` — this position seeds the route optimizer.
  * New driver tr_keys: `myRoute`, `pickupRoute`, `deliveryRoute`,
    `noRouteStops`, `noLocationForStop`, `quantity`.

## 1.6.0

* Driver COD (cash-on-delivery) wave:
  * Prominent "Cash to collect" line on cash orders in the courier order
    card, the push-order sheet and the delivery bottom sheet (tag ==
    'cash' via `order.transaction?.paymentSystem?.tag`).
  * Delivered flow on cash orders now confirms the amount actually
    received (prefilled with the order total, editable) after the
    proof-of-delivery photo and BEFORE `deliveredFinish`; a failed
    backend confirm keeps the dialog open so the order is never
    delivered-but-unrecorded. Drivers whose `can_convert_cod_to_credit`
    capability is enabled get a secondary "Record as credit" action.
  * Parcel delivered flow: parcels with a sender-declared
    `codAmount` (base_sdk ParcelOrder) show "Collect from recipient" and
    confirm the collected cash (backend settles deliveryman wallet ->
    sender wallet) before `deliveredFinishParcel`.
  * Rewired `updateOrder` / `updateParcel` status posts and the new COD
    endpoints from the dead legacy `/api/v1/dashboard/deliveryman/*`
    surface to the Frappe `/api/method/paas.api.*` convention; new
    `getDeliverymanSettingsRaw()` reads the per-driver capability flag
    without touching the legacy `DeliveryResponse` model.
  * New driver tr_keys: `cashToCollect`, `codConfirmed`,
    `collectFromRecipient`, `howMuchCashReceived`, `recordAsCredit`.

## 1.5.0

* Post-compose APK fix round for paas_driver (Build (Smart) run 31635788470,
  87 Dart compile errors), courier vertical aligned with the shared kernel:
  * `ImageCropperMarker` -> base_sdk's `ImageCropperForMarker` (same class,
    base's name; the courier pages already imported base's
    `marker_image_cropper.dart`, only the identifier was stale).
  * Selected-location storage: the legacy host stored a bare `LatLng` under
    `keyAddressSelected`; base's `LocalStorage.setAddressSelected` takes an
    `AddressData`. New `CourierStorage.saveSelectedLocation(LatLng)` wraps
    the coordinates in `AddressData.location`, and reads go through the new
    `AddressData.latitude`/`longitude` getters (base_sdk 1.9.0).
  * Language flow: `LanguageScreen(afterUpdate:)` (host-era widget, never
    composed) -> `EmbeddedWidgets.I.languageScreen(onSave:)` (comms_sdk's
    embedded widget, manager precedent) +
    `AppNotifier.changeLocale` instead of the host's `changeLanguage`.
  * `Delayed` import (base_sdk `tpying_delay.dart`) in the home page.
  * Dropped the host-era no-op args base's helpers never had:
    `AppHelpers.numberFormat(maxLength:)` (self-assigned, dead in the old
    host too) and `showCustomModalBottomSheet(isExpanded:)` (accepted but
    unused in the old host).
  * `ParcelOrder.id` is `String?` in base (commerce/orders consumes it as
    String); the courier notifier's `int?` params now get `int.tryParse` at
    the four call sites.
  * De-consted widgets using brand-mutable `AppStyle.primary`/`shimmerBase`
    (order_history, parcel_history, bottom_sheet_screen, orders_item,
    rate_customer, underline_bordered_text_field, edit_car — commerce#18
    story_page precedent) and const-qualified shop_avarat's default
    `Color` value.
  * Manifest: `confirmPasswordDoesntMatchWithNewPassword` tr_key (used by
    edit_profile_modal, absent from base).

## 1.4.0

* (retro note; shipped without a CHANGELOG entry) `app_routes`
  replaceMainRoute -> /home for driver composes; courier location boot
  hooks (zones PR #14).

## 1.3.0

* Courier vertical build-out (S-D3 of the paas_driver lib-regenerable plan):
  `lib/src/driver/` role slice ported from paas_driver main — application
  slices (home map, orders, parcels, push-order, driver, vehicles, profile),
  the Laravel deliveryman repositories moved AS-IS (decision D2:
  `CourierOrdersRepository`, `CourierParcelRepository`, `CourierRepository`
  over `/api/v1/dashboard/deliveryman/*`), courier-only models, and
  `DriverDeliveryDependencies` (di hook, revenue_sdk precedent).
* Driver templates installed to the exact host paths paas_driver's tracked
  router/pages import today: pages (home ×10, orders, order history, parcels
  ×3, parcel history, push order, profile ×7 incl. the new
  `courier_statistics_provider.dart` revenue seam, become-driver shell),
  components ×14 (incl. restaurant_item / product_item / maps_list per
  decision D3 and seven custodianship copies of driver-only widgets), and
  `delivery_adapters.dart` (vehicle-capture adapter).
* Manifest: real `home_page` template (the key existed since 1.2.0 without
  the file), `home_sdk` flag, `app_type.driver` routes for
  /home /orders /order-history /parcels /parcel-history /profile
  /become-driver, `session_policy` (deliveryman → /home, `*` fallback →
  /become-driver pending decision D1 / auth_sdk S-D4), the
  `delivery.vehicle_details` registration step (`VehicleDetailsSlide`,
  decision D5 scope: the legacy become-driver form's fields only),
  `app_routes` (replaceLoginRoute), 31 courier `tr_keys`, `asset_keys`
  (pngMyLocation, svgBalance) + custodianship asset copies.

## 1.2.0

* (pre-existing) delivery points repository, delivery/become-driver common
  pages, splash/marker custodianship assets.
