// Copyright (c) 2026 ROKCT INTELLIGENCE (PTY) LTD
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU Affero General Public License as published
// by the Free Software Foundation, version 3.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU Affero General Public License for more details.
//
// You should have received a copy of the GNU Affero General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:base_sdk/src/constants/app_constants.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:base_sdk/src/application/splash/splash_provider.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:base_sdk/src/presentation/components/whats_new_sheet.dart';
import 'package:base_sdk/src/presentation/components/new_version_sheet.dart';
import 'package:base_sdk/src/services/app_rating.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/navigation/app_routes.dart';
import 'package:base_sdk/src/navigation/signed_out_entry.dart';
import 'package:base_sdk/src/presentation/adaptive/breakpoints.dart';
import 'package:base_sdk/src/presentation/adaptive/tour_system_ui.dart';
import 'package:base_sdk/src/presentation/pages/initial/splash/folding_brand_name.dart';
import 'package:base_sdk/src/presentation/pages/initial/splash/splash_art.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:base_sdk/src/services/app_connectivity.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/minimum_build.dart';
import 'package:base_sdk/src/services/telemetry.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:base_sdk/src/services/warm_return.dart';
import 'package:base_sdk/src/sync/sync_engine.dart';

@RoutePage()
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  /// Non-null once the boot path has failed to put any real screen on top
  /// of this one, so [build] renders the stand-in below instead of leaving
  /// the splash artwork up forever. Carries only the friendly line — the
  /// reason it is set is diagnostic detail and rides telemetry.
  String? _fallbackLine;

  /// Non-null when the backend no longer serves this build: [build] shows
  /// the update page in place of the splash (no route needed, so no shell
  /// has to declare one).
  UpdateRequired? _update;

  /// Guards the retry button against a second concurrent boot.
  bool _booting = false;

  /// Coming back to the app, not a first open ([WarmReturn]): no artwork,
  /// no pause, and no waiting on the network before the app shows.
  late final bool _warm;

  /// Removes the native splash AND re-asserts the app's full-frame chrome.
  ///
  /// The splash theme runs with `windowFullscreen` (flutter_native_splash's
  /// `fullscreen: true`), so the edge-to-edge mode main() requested is
  /// applied while the splash window flags are still in force and is lost
  /// when they clear — leaving the app sitting ABOVE an opaque black
  /// navigation bar (the "bottom of the phone eats the app" band under the
  /// gesture pill). Re-asserting the mode and the shared overlay style here,
  /// at the exact moment the splash goes away, restores the full frame:
  /// content draws behind both transparent bars with white icons.
  ///
  /// The mode itself comes from [postSplashSystemUiMode]: edge-to-edge for
  /// every shipped build and every phone, immersive only for a tour build
  /// on a large screen (see `tour_system_ui.dart` for why).
  void _removeSplash() {
    FlutterNativeSplash.remove();
    applyPostSplashSystemUi(context);
    SystemChrome.setSystemUIOverlayStyle(AppStyle.systemUiOverlay);
  }

  @override
  void initState() {
    super.initState();
    _warm = WarmReturn.recent();
    WarmReturn.watch();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initializeApp();
    });
  }

  Future<void> _initializeApp() async {
    if (_booting) return;
    _booting = true;
    try {
      if (_warm) {
        await _proceedWarm();
        return;
      }
      // Backend-triggered maintenance gate: the tenant's api_status
      // endpoint reports "maintenance" while the site's maintenance_mode
      // site_config flag is set (replaces the old compile-time isMaintain).
      final backendStatus = await AppConnectivity.backendStatus();
      if (backendStatus == BackendStatus.maintenance) {
        if (!mounted) return;
        _leaveSplash('maintenance', () {
          AppRoutes.I.replaceMaintenanceRoute(context);
        });
        return;
      }

      // Minimum build: the same answer can say this build is too old.
      final update = await MinimumBuild.check();
      if (update != null) {
        _report('update_required', 'build ${update.build} is below the minimum ${update.minBuild}', extra: {
          'app': update.app,
          'build': update.build,
          'min_build': update.minBuild,
          'has_update_url': update.url != null,
        });
        if (!mounted) return;
        _removeSplash();
        setState(() => _update = update);
        return;
      }

      // Check connectivity first
      final hasConnection = await _checkConnectivity();

      if (!hasConnection) {
        // No internet - check if we have offline data to continue
        final hasOfflineData = _hasRequiredOfflineData();

        // Offline is never an error (Ray, 2026-10-05: an error showed on
        // load before he did anything). With or without cached data the
        // app starts from what it has — the login screen renders from the
        // bundled translations and handles offline sign-in itself — instead
        // of opening on the no-connection page. Which case it was rides
        // debug output only.
        if (!hasOfflineData) {
          debugPrint('==> SplashPage: offline with no cached data; '
              'starting from bundled data');
        }
        await _proceedOffline();
      } else {
        // Has internet - proceed with normal flow. Pass true if backend is up so online sync/translations fire.
        // If backend is down/unavailable, _proceedOnline won't fail; it gracefully falls back to local data/routing.
        await _proceedOnline(backendUp: backendStatus == BackendStatus.up);
      }
    } catch (e) {
      // Error occurred - check if we can proceed offline or go to login if token exists or local route
      _report('splash_bootstrap_failed', e);
      await _proceedOffline();
    } finally {
      _booting = false;
    }
  }

  /// The one telemetry door for boot failures (ADR-006): the verbatim
  /// cause — not configured, provider down, timed out, no route declared —
  /// is admin-grade detail, so it goes to the `log_frontend_error` lane and
  /// never to the screen. Same split ErrorPresenter applies everywhere
  /// else; this page cannot use ErrorPresenter itself because its snackbar
  /// needs a Scaffold that is about to be replaced.
  void _report(String type, Object detail, {Map<String, dynamic> extra = const {}}) {
    unawaited(
      TelemetryClient.I.logError(
        type: type,
        context: <String, dynamic>{
          'stage': 'splash',
          'detail': detail.toString(),
          // Whether a BASE_URL was compiled in at all separates "not
          // configured" from "configured but unreachable" without putting
          // the URL itself in the event.
          'base_url_configured': AppConstants.baseUrl.isNotEmpty,
          ...extra,
        },
      ),
    );
  }

  /// Hands the screen over to [navigate], and guarantees SOMETHING replaces
  /// this page if that fails.
  ///
  /// A composition that declares no route for the destination throws a
  /// StateError out of `_HostAppRoutes.noSuchMethod`. That used to happen
  /// inside an un-awaited future where nothing could catch it, so the app
  /// sat on the splash artwork indefinitely with no error anywhere. Now the
  /// cause goes to telemetry and the app falls back to the no-connection
  /// page, then to an in-place stand-in — a real screen either way.
  void _leaveSplash(String destination, VoidCallback navigate) {
    if (!mounted) return;
    _removeSplash();
    // The root overlay outlives this page, so the What's New sheet can open
    // on the main screen after the splash is replaced.
    final overlayContext =
        Navigator.maybeOf(context, rootNavigator: true)?.overlay?.context;
    try {
      navigate();
      if (destination == 'main' && overlayContext != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (overlayContext.mounted) {
            // What's New first; then, for GitHub installs, a newer release.
            unawaited(WhatsNewSheet.maybeShow(overlayContext).then((_) {
              if (overlayContext.mounted) return NewVersionSheet.maybeShow(overlayContext);
            }));
          }
        });
      }
      // A real page is up: from now on, going to the background counts
      // toward a quick return (not for the maintenance page).
      if (destination != 'maintenance') {
        WarmReturn.booted();
        // Send any rating that could not be sent when it was given.
        unawaited(AppRating.flush());
      }
      return;
    } catch (e) {
      _report('splash_navigation_failed', e, extra: {'destination': destination});
    }

    if (destination != 'no_connection') {
      try {
        if (!mounted) return;
        AppRoutes.I.replaceNoConnectionRoute(context);
        return;
      } catch (e) {
        _report('splash_fallback_route_failed', e,
            extra: {'destination': destination});
      }
    }

    _showFallback();
  }

  /// Last resort: render in place. Reached only when the host declares no
  /// usable route at all, which is a composition bug — but the person
  /// holding the phone still gets a screen that says the app is running
  /// without its backend, and a way to try again.
  void _showFallback() {
    if (!mounted) return;
    setState(() => _fallbackLine = _friendlyOfflineLine());
  }

  /// Friendly, named, and nothing else. The hard-coded fallback matches
  /// ErrorPresenter's: this can run before any translation has been
  /// fetched or bundled.
  static String _friendlyOfflineLine() {
    try {
      final line =
          AppHelpers.getTranslation(TrKeys.checkYourNetworkConnection).trim();
      if (line.isNotEmpty && line != 'null') return line;
    } catch (_) {
      // Fall through to the literal below.
    }
    return 'Check your network connection.';
  }

  /// The boot-time radio check. Asks [AppConnectivity.isOnline] — the one
  /// online definition — instead of re-spelling it: a third copy of the
  /// mobile/ethernet/wifi whitelist is what booted a VPN-connected phone
  /// down the offline path while it had a perfectly good network.
  Future<bool> _checkConnectivity() async {
    try {
      return AppConnectivity.isOnline(
        await Connectivity().checkConnectivity(),
      );
    } catch (e) {
      return false;
    }
  }

  bool _hasRequiredOfflineData() {
    // Check if we have essential offline data
    final translations = LocalStorage.getTranslations();
    final settings = LocalStorage.getSettingsList();

    // Return true if we have basic data to run the app offline
    return translations.isNotEmpty || settings.isNotEmpty;
  }

  Future<void> _proceedOnline({required bool backendUp}) async {
    // Boot trigger for the offline outbox: fire-and-forget so queued work
    // from a previous offline session drains without delaying startup.
    // Gated on the backend actually answering (the api_status probe in
    // _initializeApp), not just device connectivity — draining against an
    // unreachable backend only burns retry attempts toward the dead cap.
    if (backendUp) SyncEngine().kick();
    try {
      if (backendUp) {
        // Load translations first
        await ref.read(splashProvider.notifier).getTranslations(context);
      } else {
        // The api_status probe above already answered: the tenant backend
        // is not reachable. Asking it for translations anyway bought
        // nothing and cost the dio timeout twice over (the repository
        // retries the fetch under the control-role cmd), so the app sat on
        // the splash for up to a minute before falling back to exactly the
        // translations it already had. Skip straight to the token check and
        // let the app start from local data; WHY it is starting without a
        // backend is diagnostic detail, so it rides telemetry.
        _report(
          'splash_backend_unreachable',
          'api_status did not answer; starting from local data',
        );
      }

      if (!mounted) return;
      // Then check authentication. AWAITED: the callbacks below navigate,
      // and a composition that declares no route for the destination throws
      // out of AppRoutes. Un-awaited, that throw escaped into an orphan
      // future — no catch, no telemetry, no navigation, and the app simply
      // stayed on this page.
      await ref.read(splashProvider.notifier).getToken(
        context,
        backendUp: backendUp,
        goMain: () => _leaveSplash('main', () {
          AppHelpers.goHome(context);
        }),
        goLogin: _leaveSignedOut,
        // The radio dropped between the two checks: offline, not an error.
        goNoInternet: () => unawaited(_proceedOffline()),
      );
    } catch (e) {
      // If online flow fails, try offline
      _report('splash_online_boot_failed', e);
      await _proceedOffline();
    }
  }

  /// Back to the app within [WarmReturn.within]: straight to where the
  /// person was, from what is stored. The backend is asked in the
  /// background only, so queued work still drains when it answers; the
  /// maintenance gate and fresh translations wait for the next first open.
  Future<void> _proceedWarm() async {
    unawaited(AppConnectivity.backendStatus().then((s) {
      if (s == BackendStatus.up) SyncEngine().kick();
    }).catchError((Object e) {
      debugPrint('==> SplashPage: background backend check failed: $e');
    }));
    await _proceedOffline(pause: false);
  }

  Future<void> _proceedOffline({bool pause = true}) async {
    // A short pause so a first open shows the splash; none on a return.
    if (pause) await Future.delayed(const Duration(seconds: 2));

    // Check if user was previously logged in
    final token = LocalStorage.getToken();

    if (!mounted) return;

    if (token.isNotEmpty) {
      // User was logged in, go to main page
      _leaveSplash('main', () {
        AppHelpers.goHome(context);
      });
    } else {
      _leaveSignedOut();
    }
  }

  /// Nobody is signed in. Every signed-out exit from the splash comes
  /// through here — online, backend down, offline — so the decision is made
  /// once. It used to be "login, always": a launcher that Android cold-starts
  /// again and again then put a person who had chosen not to sign in back on
  /// the login page every time. [SignedOutEntry] decides now: home for a
  /// remembered Skip, or after the first run in a composition whose home
  /// works signed out; the login page otherwise. Being signed out is not an
  /// error, so nothing is reported.
  void _leaveSignedOut() {
    if (!mounted) return;
    if (SignedOutEntry.landsHome) {
      _leaveSplash('main', () {
        AppHelpers.goHome(context);
      });
      return;
    }
    unawaited(SignedOutEntry.recordLoginOffered());
    _leaveSplash('login', () {
      AppRoutes.I.replaceLoginRoute(context);
    });
  }

  /// The update page: one friendly line, Update when the backend gave a
  /// link for this platform, and Try again (after updating elsewhere, or
  /// once the backend lowers the minimum).
  Widget _updatePage(BuildContext context, UpdateRequired update) {
    final ink = AppStyle.inkFor(Theme.of(context).brightness);
    final url = update.url;
    return Scaffold(
      key: const ValueKey('splash.update_required'),
      backgroundColor: AppStyle.surfaceFor(Theme.of(context).brightness),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppHelpers.getTranslation(TrKeys.updateRequiredTitle),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.bold, color: ink),
                ),
                const SizedBox(height: 12),
                Text(
                  AppHelpers.getTranslation(TrKeys.updateRequiredBrief),
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 15, color: ink),
                ),
                const SizedBox(height: 24),
                if (url != null)
                  FilledButton(
                    key: const ValueKey('splash.update_required.update'),
                    onPressed: () async {
                      try {
                        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                      } catch (e) {
                        _report('update_link_failed', e);
                      }
                    },
                    child: Text(AppHelpers.getTranslation(TrKeys.updateNow)),
                  ),
                TextButton(
                  key: const ValueKey('splash.update_required.retry'),
                  onPressed: () {
                    setState(() => _update = null);
                    unawaited(_initializeApp());
                  },
                  child: Text(AppHelpers.getTranslation(TrKeys.tryAgain), style: GoogleFonts.inter(fontSize: 15)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Boot could not hand the screen to any route (see [_leaveSplash]).
    // Anything is better than the splash artwork forever: the app's name,
    // one friendly line, and a way to try again.
    final fallbackLine = _fallbackLine;
    if (fallbackLine != null) {
      return Scaffold(
        backgroundColor: AppStyle.surfaceFor(Theme.of(context).brightness),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FoldingBrandName(
                    name: AppHelpers.getAppName() ?? AppConstants.appTitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppStyle.inkFor(Theme.of(context).brightness),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    fallbackLine,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 15,
                      color: AppStyle.inkFor(Theme.of(context).brightness),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () {
                      setState(() => _fallbackLine = null);
                      unawaited(_initializeApp());
                    },
                    child: Text(
                      AppHelpers.getTranslation(TrKeys.tryAgain),
                      style: GoogleFonts.inter(fontSize: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final update = _update;
    if (update != null) return _updatePage(context, update);

    // A return to the app shows no splash artwork: only the app's own
    // background for the moment it takes to open the page again.
    if (_warm) {
      return Scaffold(backgroundColor: AppStyle.surfaceFor(Theme.of(context).brightness));
    }

    // Adaptive splash: the phone-shaped splash image stretched edge-to-edge
    // across a wide (tablet/desktop) window looks bad (and per core#35 no
    // image belongs there at all), so only compact windows fill the screen
    // with it. Wider windows show the app's display name at the center of
    // the screen with a slow "breathing" pulse — the same mechanics as
    // paas_pos's LoadingAnimation splash — so the desktop boot screen is
    // branded without any artwork or a bare spinner.
    if (!windowSizeOf(context).isCompact) {
      return Scaffold(
        backgroundColor: AppStyle.surfaceFor(Theme.of(context).brightness),
        body: Stack(
          fit: StackFit.expand,
          children: [
            Center(child: _BreathingBrandName()),
            _poweredByFooter(),
          ],
        ),
      );
    }
    // An app's own approved splash scene, drawn in code (SplashArt).
    final art = SplashArt.builder;
    if (art != null) {
      return Scaffold(
        backgroundColor: AppStyle.surfaceFor(Theme.of(context).brightness),
        body: SizedBox.expand(child: art(context)),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white, // Ensure background color for dark theme
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset("assets/images/splash.png", fit: BoxFit.fill),
          // The artwork does not follow the theme, so the line takes its
          // ink from the artwork's own bottom edge (see _PoweredBy).
          _poweredByFooter(onArtwork: true),
        ],
      ),
    );
  }
}

/// "from ROKCT" pinned to the bottom of the splash, above the safe area.
Widget _poweredByFooter({bool onArtwork = false}) => Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Center(child: _PoweredBy(onArtwork: onArtwork)),
        ),
      ),
    );

/// The two-row sign-off, after WhatsApp's "from Meta": row one "from" small,
/// row two "ROKCT" in bold capitals, both centred.
///
/// Colour is the splash text's own ink ([AppStyle.inkFor]), so it flips with
/// the theme like the wide-window name does. On the phone the splash is
/// artwork that ignores the theme (base's is orange, an app's can be dark),
/// so there the ink follows the artwork instead: the bottom strip of the
/// splash image is sampled once, and the line is dark ink on a light strip
/// and light ink on a dark one. No backing shape.
class _PoweredBy extends StatefulWidget {
  const _PoweredBy({this.onArtwork = false});

  /// True on the phone artwork, where the ink follows the image.
  final bool onArtwork;

  @override
  State<_PoweredBy> createState() => _PoweredByState();
}

class _PoweredByState extends State<_PoweredBy> {
  /// The artwork's brightness under the line, once sampled.
  Brightness? _artwork;

  @override
  void initState() {
    super.initState();
    if (widget.onArtwork) _sampleArtwork();
  }

  Future<void> _sampleArtwork() async {
    try {
      final brightness = await splashArtworkBrightness(
        await rootBundle.load('assets/images/splash.png'),
      );
      if (mounted) setState(() => _artwork = brightness);
    } catch (_) {
      // No artwork or an undecodable one: keep the theme's ink.
    }
  }

  @override
  Widget build(BuildContext context) {
    // Light artwork reads like a light theme (dark ink) and dark artwork
    // like a dark theme (light ink).
    final ink = AppStyle.inkFor(_artwork ?? Theme.of(context).brightness);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'from',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 12, color: ink),
        ),
        Text(
          'ROKCT',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
            color: ink,
          ),
        ),
      ],
    );
  }
}

/// Whether the bottom eighth of a splash image, where "from ROKCT" sits, is
/// light or dark. The image is decoded at 32 px wide (the splash is drawn
/// with [BoxFit.fill], so its bottom edge is the screen's) and the strip's
/// mean relative luminance decides.
@visibleForTesting
Future<Brightness> splashArtworkBrightness(ByteData data) async {
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    targetWidth: 32,
  );
  final image = (await codec.getNextFrame()).image;
  final pixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final width = image.width;
  final height = image.height;
  image.dispose();
  if (pixels == null || width == 0 || height == 0) {
    throw StateError('splash artwork has no pixels');
  }
  final firstRow = height - (height / 8).ceil();
  var sum = 0.0;
  var count = 0;
  for (var y = firstRow; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final i = (y * width + x) * 4;
      sum += Color.fromARGB(255, pixels.getUint8(i), pixels.getUint8(i + 1),
              pixels.getUint8(i + 2))
          .computeLuminance();
      count++;
    }
  }
  return sum / count > 0.4 ? Brightness.light : Brightness.dark;
}

/// The wide-window boot brand: the app's display name "breathing" at the
/// center of the screen.
///
/// Mechanics mirror paas_pos's LoadingAnimation reference: an
/// [AnimationController] at [AppConstants.animationDuration] x11 (~4.1 s per
/// half-cycle) repeating with `reverse: true` through an easeInOut curve,
/// driving opacity 0.5 -> 1.0 and scale 0.95 -> 1.0 together. The name is
/// resolved the way the rest of base_sdk does it (server 'title' setting via
/// [AppHelpers.getAppName], falling back to the composed app's
/// [AppConstants.appTitle]) and sized off the window width (20%, clamped
/// 40-80) exactly like the reference. The name itself is a
/// [FoldingBrandName]: a dotted name shows in full, then its suffix slides
/// into the stem; a plain name is unchanged.
class _BreathingBrandName extends StatefulWidget {
  const _BreathingBrandName();

  @override
  State<_BreathingBrandName> createState() => _BreathingBrandNameState();
}

class _BreathingBrandNameState extends State<_BreathingBrandName>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: AppConstants.animationDuration * 11,
      vsync: this,
    )..repeat(reverse: true);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double fontSize =
        (MediaQuery.sizeOf(context).width * 0.2).clamp(40.0, 80.0).toDouble();
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Opacity(
          opacity: 0.5 + (_animation.value * 0.5),
          child: Transform.scale(
            scale: 0.95 + (_animation.value * 0.05),
            child: child,
          ),
        );
      },
      child: FoldingBrandName(
        name: AppHelpers.getAppName() ?? AppConstants.appTitle,
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
          color: AppStyle.inkFor(Theme.of(context).brightness),
        ),
      ),
    );
  }
}
