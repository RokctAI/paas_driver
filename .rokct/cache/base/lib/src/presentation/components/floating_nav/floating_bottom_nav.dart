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

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:remixicon/remixicon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../application/floating/floating_provider.dart';
import '../../../constants/app_constants.dart';
import '../../adaptive/breakpoints.dart';
import '../../theme/app_style.dart';
import '../../../services/app_helpers.dart';
import '../../../services/tr_keys.dart';
import '../blur_wrap.dart';
import '../new_version_sheet.dart' show NewVersionDownload;
import '../user_avatar.dart';
import 'bottom_navigator_item.dart';
import 'floating_nav_mode.dart';

// FloatingNavTab moved to floating_nav_mode.dart when the pill gained modes;
// re-exported so every existing importer of this file still resolves it.
export 'floating_nav_mode.dart';
// The shared fold above the pill (tour 1114), for every importer.
export 'floating_nav_fold.dart';

/// The composer block's raised fill.
///
/// Deliberately dark in BOTH themes — like the tab pill, which has always
/// been a dark housing with white contents whatever the app theme is — so
/// one set of white icons and text reads correctly either way.
///
/// Near-solid rather than the tab pill's 30% wash: this block has to read
/// as a raised object sitting ON the lesson, and a translucent panel over a
/// dark board disappears into it.
Color get _blockFill => Color.alphaBlend(
  AppStyle.white.withOpacity(0.10),
  AppStyle.bottomNavigationBarColor,
);

/// A resting control on the block: solid and DARKER than the surface it
/// sits on, the way the reference composer's buttons are.
Color get _controlFill => AppStyle.bottomNavigationBarColor;

/// The app's ONE bottom bar — nav_floating.html's recovered spec wired from
/// its three original pieces (none of them new):
///
///  * [BlurWrap] — the blurred, translucent housing that floats with a
///    margin above the bottom edge, never docked flush (paas_customer
///    main_page.dart composition at c273ab26^);
///  * [BottomNavigatorItem] — icon + label + indicator on the active tab
///    only, other tabs icon-only;
///  * `floatingProvider` — the generic scroll-collapse signal
///    ([BottomNavigatorItem.shouldHide] reads exactly this), moved out of
///    marketplace_sdk.
///
/// Hosts place it in a Stack over the page body and hand it a
/// [FloatingNavMode] saying what it should contain right now:
///
///  * [FloatingNavTabsMode] — the root tab bar. The original behaviour,
///    pixel-for-pixel unchanged, right down to the small dash under the
///    active tab ([FloatingNavTabsMode.indicator] lets a host swap the
///    dash for a filled rounded rectangle; saying nothing keeps the dash).
///    When the page passes [FloatingNavTabsMode.back], the pill grows a
///    leading back segment — PopButton's chevron + label + brand dash
///    inside the pill housing, hairline-split from the tabs — which
///    becomes the screen's ONE back affordance (see [FloatingNavBack]:
///    such a page renders no PopButton or AppBar back of its own).
///  * [FloatingNavControlsMode] — controls. With no
///    [FloatingNavControlsMode.input] it stays a pill of round buttons
///    (the shape telephony's call controls want); with one it becomes the
///    composer block: a rounded rectangle with the text field on its own
///    line and the controls arranged beneath it, modelled on the Claude
///    mobile composer.
///
/// The composer is a COLUMN by design, not a row with a field wedged into
/// it. That is what makes the planned "bar grows upward to ask a question"
/// behaviour an extra row in an existing stack rather than a redesign — and
/// the whole surface is already wrapped in an [AnimatedSize], so growing is
/// a height change that animates rather than a new panel appearing.
class FloatingBottomNav extends ConsumerStatefulWidget {
  final FloatingNavMode mode;

  const FloatingBottomNav({super.key, required this.mode});

  @override
  ConsumerState<FloatingBottomNav> createState() => _FloatingBottomNavState();
}

class _FloatingBottomNavState extends ConsumerState<FloatingBottomNav> {
  /// Whether the emoji strip is expanded above the bar. Local to the bar
  /// and never persisted: it closes the moment a reaction is sent, and a
  /// bar that isn't on screen has nothing to remember.
  bool _reactionsOpen = false;

  /// The last emoji this student actually sent, which becomes the
  /// reactions button's face. Reacting again is then a single tap on the
  /// thing they already chose, instead of reopening a picker to select the
  /// same emoji every time. Session-scoped by design — it follows the bar,
  /// and a bar that isn't on screen has nothing to remember.
  String? _lastReaction;

  // The update download's progress lives in the tab pill while it runs
  // (Ray, 2026-12-09: "modal can close, progress needs to stay in floating
  // nav"), so the bar redraws as it moves.
  @override
  void initState() {
    super.initState();
    NewVersionDownload.progress.addListener(_downloadMoved);
    NewVersionDownload.ready.addListener(_downloadMoved);
    NewVersionDownload.failed.addListener(_downloadMoved);
  }

  @override
  void dispose() {
    NewVersionDownload.progress.removeListener(_downloadMoved);
    NewVersionDownload.ready.removeListener(_downloadMoved);
    NewVersionDownload.failed.removeListener(_downloadMoved);
    super.dispose();
  }

  void _downloadMoved() {
    if (mounted) setState(() {});
  }

  /// One line, as every nav notice: "Downloading 1.2.20 · 42%" and Cancel.
  FloatingNavNotice? _downloadNotice() {
    final p = NewVersionDownload.progress.value;
    final t = AppHelpers.getTranslation;
    final v = NewVersionDownload.version;
    // Downloaded but not installed yet (Android asked to allow installs, or
    // the installer was closed): one tap installs the kept file.
    if (p == null && NewVersionDownload.ready.value != null) {
      return FloatingNavNotice(
        message: '${t(TrKeys.updateReady)}${v == null ? '' : ' $v'}',
        actionLabel: t(TrKeys.install),
        onAction: () => unawaited(NewVersionDownload.install()),
        warning: false,
      );
    }
    // The download stopped (no network for too long, the server failed):
    // say so where the progress was, with Try again, instead of the line
    // just vanishing (Ray 2026-12-18: "when I come back I won't find it").
    if (p == null && NewVersionDownload.failed.value) {
      return FloatingNavNotice(
        message: '${t(TrKeys.updateDownloadStopped)}${v == null ? '' : ' $v'}',
        actionLabel: t(TrKeys.updateTryAgain),
        onAction: () => unawaited(NewVersionDownload.retry()),
        onDismiss: () => NewVersionDownload.failed.value = false,
        warning: false,
      );
    }
    if (p == null) return null;
    return FloatingNavNotice(
      message: '${t(TrKeys.downloading)}${v == null ? '' : ' $v'} · ${(p * 100).round()}%',
      actionLabel: t(TrKeys.cancel),
      onAction: NewVersionDownload.cancel,
      warning: false,
      // The chip fills like the limit notices (Ray, 2026-12-12: use the
      // warning element), so the bar moves visibly as the file arrives.
      fill: p,
    );
  }

  @override
  void didUpdateWidget(covariant FloatingBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Leaving controls mode (or losing the reactions) must not leave an
    // orphaned strip floating over the next screen.
    final mode = widget.mode;
    if (_reactionsOpen &&
        (mode is! FloatingNavControlsMode || mode.reactions.isEmpty)) {
      _reactionsOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    // TABLET-MODE PLACEMENT — tabs mode only. In a tablet-mode window
    // (>= 600 logical px) the tab bar sits where the page, else the app,
    // says: the page's tabletPlacement wins, the composed
    // AppConstants.tabletNavPlacement is the app-wide answer, and the
    // kernel default is bottomCenter — which falls through to the
    // untouched layout below, so a fleet that opts into nothing renders
    // exactly as before. Compact windows never reach this branch, and a
    // controls bar (session/call) never consults placement: controls
    // stay where the thumbs are regardless of window size.
    if (mode is FloatingNavTabsMode && windowSizeOf(context).isAtLeastMedium) {
      // THE BARE BACK PILL — back with no tabs and no trailing actions —
      // is not a tab bar and consults no placement. The approved
      // two-state nav rule (design strip section 12, frame 12d): "the nav
      // sits at bottom center unless i tell you to snap it on the right.
      // but back with no other buttons sit at the corner." The corner is
      // the bottom-END one, the same spot PlaneHost parks its pill in —
      // not a one-button rail at the start edge, not bottom center.
      if (mode.back != null && !mode.hasEntries && mode.companion == null) {
        return _backCorner(mode.back!);
      }
      final placement = mode.tabletPlacement ?? AppConstants.tabletNavPlacement;
      switch (placement) {
        case FloatingNavPlacement.bottomCenter:
          // Today's layout, below, unchanged.
          break;
        case FloatingNavPlacement.hidden:
          // Renders nothing and intercepts nothing — a shrunk box has no
          // hit area, so taps land on whatever the page put there.
          return const SizedBox.shrink();
        case FloatingNavPlacement.railStart:
        case FloatingNavPlacement.railEnd:
          return _tabsRail(mode, placement);
      }
    }
    // The composer must ride above the keyboard rather than under it.
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    // The tab pill is a small centered island; the composer is a full-width
    // block and wants the narrower margin its reference has.
    final side = mode is FloatingNavControlsMode && mode.input != null
        ? 12.w
        : 20.w;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: side,
          right: side,
          bottom: 18.h + keyboard,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The emoji strip rides directly above the bar and pushes
            // nothing else around — it only exists while open.
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: Alignment.bottomCenter,
              child:
                  _reactionsOpen &&
                      mode is FloatingNavControlsMode &&
                      // A risen panel owns the moment; the emoji strip must
                      // not float above it.
                      mode.panel == null
                  ? Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: _ReactionStrip(
                        emojis: mode.reactions,
                        enabled: mode.reactionsEnabled,
                        onReact: (emoji) {
                          setState(() {
                            _reactionsOpen = false;
                            _lastReaction = emoji;
                          });
                          mode.onReaction?.call(emoji);
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            // The bar is anchored at the bottom, so growing moves only its
            // TOP edge upward — long enough and eased enough to read as the
            // bar rising, not as a panel blinking into place.
            AnimatedSize(
              duration: const Duration(milliseconds: 340),
              curve: Curves.easeOutCubic,
              alignment: Alignment.bottomCenter,
              child: switch (mode) {
                FloatingNavTabsMode() => _tabsPill(mode),
                FloatingNavControlsMode() => _controlsSurface(mode),
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Mode 1 — untouched: the same [BottomNavigatorItem] row the bar has
  /// always drawn, in the same 100-radius pill, including the
  /// scroll-collapse signal and the active-tab indicator (the host's
  /// choice of dash or rectangle; dash unless it says otherwise).
  Widget _tabsPill(FloatingNavTabsMode mode) {
    final isScrolling = ref.watch(floatingProvider).isScrolling;
    final companion = mode.companion;
    // A notice sits INSIDE the pill, on one line above the tabs (Ray,
    // 2026-12-06). The pill grows UP only: it keeps the tabs' own width,
    // because the notice reports no intrinsic width of its own.
    final notice = mode.notice ?? _downloadNotice();
    final tabsRow = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        // The leading back segment — PopButton's chevron + label + brand
        // dash moved inside the pill, split from the tabs by a hairline.
        // Rendered only when the page passes [FloatingNavTabsMode.back]
        // (i.e. when it can pop); the page then draws no back button of
        // its own. The bar's one navigation exception — it never carries
        // the active indicator (see FloatingNavBack).
        if (mode.back != null) ...[
          _BackSegment(back: mode.back!),
          // The hairline splits back from the tabs. A back-only pill —
          // empty tabs, no trailing actions: the no-tab-set apps'
          // pushed routes — has nothing to split from, so it draws none.
          if (mode.hasEntries)
            Container(
              width: 1,
              height: 26.r,
              margin: EdgeInsets.symmetric(horizontal: 4.r),
              color: AppStyle.white.withValues(alpha: 0.16),
            ),
        ],
        for (var i = 0; i < mode.tabs.length; i++)
          BottomNavigatorItem(
            selectItem: () {
              ref.read(floatingProvider.notifier).changeScrolling(false);
              mode.onSelect(i);
            },
            index: i,
            currentIndex: mode.currentIndex,
            isScrolling: isScrolling,
            selectIcon: mode.tabs[i].selectIcon,
            unSelectIcon: mode.tabs[i].unSelectIcon,
            label: mode.tabs[i].label,
            marker: mode.tabs[i].marker,
            indicator: mode.indicator,
          ),
        if (mode.profile != null) _ProfileEntry(profile: mode.profile!),
        // Not destinations: these invoke a mode rather than moving the
        // viewer, so they never carry the active indicator.
        for (final action in mode.trailing)
          _NavActionButton(action: action, compact: true),
      ],
    );
    final pill = _Housing(
      radius: notice == null ? 100.r : 30.r,
      // With a companion the pill and the button beside it scale down
      // together, so the Row below does the fitting instead.
      fitted: companion == null && notice == null,
      height: notice == null ? 60.r : null,
      padding: notice == null
          ? EdgeInsets.symmetric(horizontal: 10.r)
          : EdgeInsets.fromLTRB(10.r, 10.r, 10.r, 0),
      child: notice == null
          ? tabsRow
          : IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NoIntrinsicWidth(
                    floor: 220.r,
                    child: FloatingNavNoticeStrip(notice: notice),
                  ),
                  SizedBox(height: 60.r, child: tabsRow),
                ],
              ),
            ),
    );
    if (companion == null) return pill;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                pill,
                _CompanionButton(action: companion),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Mode 1 as the bare Back pill in a tablet-mode window: the pushed
  /// pages of the no-tab-set apps (driver/delivery) and every SDK page
  /// that draws its own back-only nav outside a `PlaneHost`. Parked at
  /// the bottom-END corner — 16 logical in from both edges, inside the
  /// SafeArea, exactly the [FloatingBackPill] placement `PlaneHost` uses
  /// for a pushed plane, so the two read as one rule: "back with no
  /// other buttons sit at the corner" (Ray, 2026-08-29 12:36Z; frame 12d
  /// approved 14:38Z). Directional, so the corner flips in RTL.
  ///
  /// Self-aligning like [_tabsRail]: hosts wrap this widget in a
  /// bottom-centered [Align] inside a full-size Stack slot, which hands
  /// loose full-size constraints; the [Align] here fills them and places
  /// the pill itself, so no host needs rewriting. Where a host gives it
  /// only a Column row (unbounded height) the Align shrink-wraps and the
  /// pill still hugs the END edge. The keyboard inset is kept from the
  /// bottom pill's layout so a corner pill rides above the keyboard the
  /// way the centered one always has.
  Widget _backCorner(FloatingNavBack back) {
    final keyboard = MediaQuery.of(context).viewInsets.bottom;
    return Align(
      alignment: AlignmentDirectional.bottomEnd,
      child: Padding(
        padding: EdgeInsetsDirectional.only(end: 16, bottom: 16 + keyboard),
        child: SafeArea(child: FloatingBackPill(back: back)),
      ),
    );
  }

  /// Mode 1 in a tablet-mode window that opted into a side rail: the SAME
  /// [BottomNavigatorItem]s (same taps, same scroll-collapse signal, same
  /// indicator choice) in a Column instead of a Row, inside the same
  /// frosted [_Housing] pill turned on its side — so the rail reads as
  /// the bottom bar having moved, not as a different component.
  ///
  /// SELF-ALIGNING BY DESIGN. Existing host sites wrap this widget in
  /// `Align(alignment: Alignment.bottomCenter)` inside a full-size Stack.
  /// That outer Align hands its child LOOSE constraints at the full
  /// available size, so the [Align] returned here — with null width/height
  /// factors — expands to fill them and then places the rail on its own
  /// start/end edge, vertically centered. The outer bottomCenter has
  /// nothing left to position (the child fills the area), so a host does
  /// not need rewriting to opt in — it only needs to give the widget
  /// room (a full-size Stack slot such as `Positioned.fill`, or the
  /// existing full-size Align). [AlignmentDirectional] keeps the rail
  /// RTL-aware: railStart hugs the right edge in a right-to-left app.
  ///
  /// SafeArea keeps the rail off notches and system edges. The keyboard
  /// is deliberately ignored: a vertically-centered rail does not sit in
  /// the keyboard's way, and viewInsets would only make it jump.
  /// The vertical Flexible+FittedBox mirrors [_Housing.fitted]'s
  /// horizontal guard: on a window that is tablet-mode wide but short
  /// (a landscape phone), the rail scales down instead of overflowing.
  Widget _tabsRail(FloatingNavTabsMode mode, FloatingNavPlacement placement) {
    final isScrolling = ref.watch(floatingProvider).isScrolling;
    final rail = _Housing(
      radius: 100.r,
      fitted: false,
      width: 60.r,
      padding: EdgeInsets.symmetric(vertical: 10.r),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // The same back segment leading the rail, stacked the way the
          // rail's tabs are — chevron over label over the brand dash —
          // with the hairline turned horizontal beneath it.
          if (mode.back != null) ...[
            _BackSegment(back: mode.back!, vertical: true),
            // Same rule as the bottom pill: a back-only rail draws no
            // hairline — there are no tabs to split from.
            if (mode.hasEntries || mode.companion != null)
              Container(
                height: 1,
                width: 26.r,
                margin: EdgeInsets.symmetric(vertical: 4.r),
                color: AppStyle.white.withValues(alpha: 0.16),
              ),
          ],
          for (var i = 0; i < mode.tabs.length; i++)
            BottomNavigatorItem(
              selectItem: () {
                ref.read(floatingProvider.notifier).changeScrolling(false);
                mode.onSelect(i);
              },
              index: i,
              currentIndex: mode.currentIndex,
              isScrolling: isScrolling,
              selectIcon: mode.tabs[i].selectIcon,
              unSelectIcon: mode.tabs[i].unSelectIcon,
              label: mode.tabs[i].label,
              marker: mode.tabs[i].marker,
              indicator: mode.indicator,
            ),
          // Same rule as the bottom pill: these invoke a mode rather than
          // moving the viewer, so they never carry the active indicator.
          if (mode.profile != null)
            Padding(
              padding: EdgeInsets.only(top: 8.r),
              child: _ProfileEntry(profile: mode.profile!),
            ),
          for (final action in mode.trailing)
            _NavActionButton(
              action: action,
              compact: true,
              margin: EdgeInsets.only(top: 8.r),
            ),
          // The rail has no room beside it, so the companion rides at its
          // end, still a round button with its badge.
          if (mode.companion != null)
            _NavActionButton(
              action: mode.companion!,
              compact: true,
              margin: EdgeInsets.only(top: 8.r),
            ),
        ],
      ),
    );
    return Align(
      alignment: placement == FloatingNavPlacement.railStart
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: 18.w, end: 18.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: FittedBox(fit: BoxFit.scaleDown, child: rail),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Modes 2 and 3. Controls never collapse on scroll: unlike tabs they are
  /// the only way to act on what is on screen, and a session bar that hides
  /// itself mid-lesson strands the student.
  Widget _controlsSurface(FloatingNavControlsMode mode) {
    // Once something has been sent, the button wears that emoji and a tap
    // sends it again; a long press reopens the picker to change it. Until
    // then it is the neutral face and a tap opens the picker.
    final repeat = _lastReaction;
    final reactionsButton = mode.reactions.isEmpty
        ? null
        : _NavActionButton(
            compact: mode.input != null,
            emoji: _reactionsOpen ? null : repeat,
            onLongPress: mode.reactionsEnabled && repeat != null
                ? () => setState(() => _reactionsOpen = !_reactionsOpen)
                : null,
            action: FloatingNavAction(
              icon: _reactionsOpen
                  ? Remix.emotion_happy_fill
                  : Remix.emotion_happy_line,
              label: mode.reactionsLabel,
              active: _reactionsOpen,
              onTap: !mode.reactionsEnabled
                  ? null
                  : (repeat != null && !_reactionsOpen)
                  ? () => mode.onReaction?.call(repeat)
                  : () => setState(() => _reactionsOpen = !_reactionsOpen),
            ),
          );

    // Nothing to type and nothing risen: the bar stays the round pill of
    // round buttons. This is the shape a call bar wants, so telephony gets
    // it by passing no input.
    if (mode.input == null && mode.panel == null && mode.notice == null) {
      return _Housing(
        radius: 100.r,
        fitted: true,
        height: 60.r,
        padding: EdgeInsets.symmetric(horizontal: 10.r),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            if (reactionsButton != null) reactionsButton,
            for (final action in mode.leadingActions)
              _NavActionButton(action: action),
            for (final action in mode.actions) _NavActionButton(action: action),
          ],
        ),
      );
    }

    // The composer block: whatever has risen on top, then the field on its
    // own line, then the controls — reactions at the leading edge, the
    // session toggles at the trailing edge. ONE raised rounded rectangle
    // that gets taller, not a row of separate clumps and not a second card.
    return _ComposerBlock(
      input: mode.input,
      panel: mode.panel,
      // The chat box shows the update download too (Ray, 2026-12-12: not
      // sure it was still updating once the sheet closed in chat).
      notice: mode.notice ?? (mode.input != null ? _downloadNotice() : null),
      leading: reactionsButton,
      leadingActions: mode.leadingActions,
      target: mode.target,
      actions: mode.actions,
    );
  }
}

/// The pill's leading back segment ([FloatingNavTabsMode.back]).
///
/// `PopButton`'s exact visual DNA — the chevron, the 12sp white label,
/// the 4x24 brand-primary dash rounded on top — relocated INTO the pill
/// housing, on the same 45.h row rhythm as [BottomNavigatorItem] so the
/// pill keeps one height. [vertical] is the tablet-mode side rail's
/// stacking: the same three elements in a column on the rail's own
/// 45.h x 60.w item footprint, chevron over label over dash, matching how
/// the rail's active tab already stacks.
///
/// Tapping runs [FloatingNavBack.onTap], else `Navigator.maybePop`. A
/// page that passes back draws no other back affordance (no floating
/// `PopButton`, no AppBar leading), so one back exists per screen.
class _BackSegment extends StatelessWidget {
  final FloatingNavBack back;

  /// The tablet-mode side rail's stacking. False — the bottom pill — is
  /// the row layout the design frames show.
  final bool vertical;

  const _BackSegment({required this.back, this.vertical = false});

  @override
  Widget build(BuildContext context) {
    // The dash is PopButton's: always brand-primary — this segment is not
    // a tab, never carries the active indicator, and the dash here is
    // identity, not selection.
    final dash = Container(
      height: 4.h,
      width: 24.w,
      decoration: BoxDecoration(
        color: AppStyle.primary,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(100.r),
          topRight: Radius.circular(100.r),
        ),
      ),
    );

    final Widget body;
    if (vertical) {
      // The rail: chevron over label over dash, mirroring the rail's
      // active-tab stack (same FittedBox guard against short windows).
      body = SizedBox(
        height: 45.h,
        width: 60.w,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(back.icon, size: 24.r, color: AppStyle.white),
                    Text(
                      back.label,
                      style: TextStyle(
                        color: AppStyle.white,
                        fontSize: 9.sp,
                        // Same fallback guard as BottomNavigatorItem: the
                        // pill can float with no Material ancestor, and
                        // the debug underline must never apply.
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            dash,
          ],
        ),
      );
    } else {
      // The bottom pill: PopButton's own row — chevron beside the
      // label-over-dash stack.
      body = SizedBox(
        height: 45.h,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(back.icon, size: 20.r, color: AppStyle.white),
            SizedBox(width: 4.w),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  back.label,
                  style: TextStyle(
                    color: AppStyle.white,
                    fontSize: 12.sp,
                    // Same fallback guard as BottomNavigatorItem (the pill
                    // can float with no Material ancestor).
                    decoration: TextDecoration.none,
                  ),
                ),
                SizedBox(height: 3.h),
                dash,
              ],
            ),
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      label: back.label,
      child: GestureDetector(
        onTap: back.onTap ?? () => Navigator.maybePop(context),
        child: Container(
          // Transparent but painted, so the whole segment is tappable.
          // The vertical rail adds no side padding: its 60.w footprint
          // already fills the rail housing, exactly like the tabs.
          color: AppStyle.transparent,
          padding: vertical
              ? EdgeInsets.zero
              : EdgeInsets.symmetric(horizontal: 10.w),
          child: body,
        ),
      ),
    );
  }
}

/// The back segment alone, in the pill's own housing — for hosts that
/// place the screen's ONE back affordance themselves instead of showing
/// the full floating nav (a `PlaneHost` plane layout parks it at the
/// bottom-END corner per the approved ruling: "back button should
/// always be at a corner" / "back be on the right"; [FloatingBottomNav]
/// parks its own bare Back there in a tablet-mode window). Deliberately
/// carries NO SafeArea, margin, or alignment — placement belongs to the
/// caller; the pill is only the approved look: the same blurred housing,
/// the same back segment, the same 60-radius row rhythm as the tab
/// pill's back. The one-back-per-screen rule from [FloatingNavBack]
/// applies unchanged.
class FloatingBackPill extends StatelessWidget {
  final FloatingNavBack back;

  const FloatingBackPill({super.key, required this.back});

  @override
  Widget build(BuildContext context) {
    return _Housing(
      radius: 100.r,
      fitted: false,
      height: 60.r,
      padding: EdgeInsets.symmetric(horizontal: 10.r),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [_BackSegment(back: back)],
      ),
    );
  }
}

/// The shared blurred housing the tab pill and the button-only control
/// pill sit in — same blur, same translucent fill, same float above the
/// bottom edge, so a mode change reads as the SAME bar changing what it
/// offers rather than a different widget appearing.
class _Housing extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsets padding;
  final double? height;

  /// Set by the tablet-mode side rail — the pill turned on its side keeps
  /// a fixed cross-axis width the way the bottom pill keeps a fixed
  /// [height]. Null everywhere else, exactly as before.
  final double? width;

  /// These modes scale down on desktop-wide windows instead of
  /// overflowing. The composer is not fitted: it stretches to the
  /// available width, which a [FittedBox] cannot give it.
  final bool fitted;

  const _Housing({
    required this.child,
    required this.radius,
    required this.padding,
    required this.fitted,
    this.height,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final surface = BlurWrap(
      radius: BorderRadius.circular(radius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        decoration: BoxDecoration(
          // Was a 30% wash of bottomNavigationBarColor (0xFF191919). The
          // housing is DELIBERATELY the same dark pill in both themes, with
          // pinned-white contents (see _blockFill above) - but at 30% the
          // fill took 70% of whatever page it floated over, so on a light
          // page (surfaceLight #ECECEF, bgGrey #F4F5F8) the pill measured
          // ~#ACACAE-#B2B3B5 and its white chevron and label sat at
          // 2.1-2.3:1, under the 4.5:1 WCAG floor. 70% is the smallest
          // round alpha that keeps white ink at >= 4.5:1 over ANY page
          // (6.48:1 on pure white; 60% is the exact floor at 4.61:1, no
          // margin) while leaving the dark-page look as it was
          // (#131313 -> #161616 over surfaceDark). Same size, radius,
          // blur and placement; only the fill's alpha moves.
          // Reduced to 50% (2026-10-14) so the frosted blur shows through.
          // This is below the 70% that kept white ink at 4.5:1 on light
          // pages: labels on a light page will fall under WCAG AA.
          color: AppStyle.bottomNavigationBarColor.withValues(alpha: 0.5),
          borderRadius: BorderRadius.all(Radius.circular(radius)),
        ),
        height: height,
        width: width,
        child: Padding(padding: padding, child: child),
      ),
    );
    if (!fitted) return surface;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: surface),
        ),
      ],
    );
  }
}

/// The composer block — ONE raised rounded rectangle, modelled on the
/// Claude mobile composer: the text sits directly on the block with the
/// controls in a row beneath it. Deliberately not a text field nested in a
/// second bordered pill inside a panel; that reads as faint boxes inside
/// boxes rather than as one raised object.
///
/// Disabled is shown, never hidden: the text stays put, dimmed and
/// padlocked, and the placeholder is what says so.
class _ComposerBlock extends StatefulWidget {
  final FloatingNavInput? input;
  final Widget? panel;
  final FloatingNavNotice? notice;
  final Widget? leading;
  final List<FloatingNavAction> leadingActions;
  final FloatingNavTarget? target;
  final List<FloatingNavAction> actions;

  const _ComposerBlock({
    required this.actions,
    this.leadingActions = const [],
    this.target,
    this.input,
    this.panel,
    this.notice,
    this.leading,
  });

  @override
  State<_ComposerBlock> createState() => _ComposerBlockState();
}

class _ComposerBlockState extends State<_ComposerBlock> {
  final TextEditingController _own = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _hasText = false;
  bool _focused = false;
  // One field moving between the closed and open layouts keeps its focus.
  final GlobalKey _fieldKey = GlobalKey();

  /// The caller's controller when it passes one (a draft kept per chat),
  /// else the bar's own.
  TextEditingController get _controller => widget.input?.controller ?? _own;

  void _textChanged() {
    final has = _controller.text.trim().isNotEmpty;
    if (has != _hasText) setState(() => _hasText = has);
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_textChanged);
    _hasText = _controller.text.trim().isNotEmpty;
    _focus.addListener(() {
      if (_focus.hasFocus != _focused)
        setState(() => _focused = _focus.hasFocus);
      widget.input?.onFocusChanged?.call(_focus.hasFocus);
    });
  }

  @override
  void didUpdateWidget(covariant _ComposerBlock old) {
    super.didUpdateWidget(old);
    final was = old.input?.controller ?? _own;
    if (was != _controller) {
      was.removeListener(_textChanged);
      _controller.addListener(_textChanged);
      _hasText = _controller.text.trim().isNotEmpty;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_textChanged);
    _own.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Closed: nothing typed, not focused, nothing risen above the field.
  bool get _collapsed =>
      !_focused && !_hasText && widget.panel == null && widget.input != null;

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    widget.input?.onSubmit?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    final panel = widget.panel;
    final enabled = input != null && input.enabled && input.onSubmit != null;
    // Frosted glass, like the tab pill and like a video call's controls:
    // the board, video or photo behind stays visible through it. That is
    // the whole point of the material, so the fill stays translucent and a
    // heavier blur does the work.
    //
    // The hairline edge is what makes that safe: over a black board a
    // translucent panel has no silhouette at all, and the block stopped
    // reading as raised. The border gives it one on ANY background, so the
    // frost never costs legibility.
    // A tap anywhere on the block, not only on the text line, starts
    // typing. The buttons inside still win their own taps.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled && panel == null ? _focus.requestFocus : null,
      child: BlurWrap(
        radius: BorderRadius.circular(26.r),
        blur: 22,
        child: Container(
          decoration: BoxDecoration(
            color: _blockFill.withOpacity(0.55),
            borderRadius: BorderRadius.circular(26.r),
            border: Border.all(color: AppStyle.white.withOpacity(0.10)),
          ),
          padding: EdgeInsets.fromLTRB(16.r, 14.r, 16.r, 12.r),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // What the bar has grown to show occupies the top of the SAME
              // block. There is no second card behind: the block itself gets
              // taller and the composer below simply rides up with it, so the
              // frosted material and its single edge are never duplicated.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.18),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: panel == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: EdgeInsets.only(bottom: 14.h),
                        child: panel,
                      ),
              ),
              // Visible but out of play while something has risen: the
              // composer and controls stay exactly where they were, so the
              // surface reads as one object that grew, faded back hard
              // because the risen content owns the moment.
              // The notice (FloatingNavControlsMode.notice): one line at
              // the top of the chat box, inside it (Ray, 2026-12-06).
              if (widget.notice != null)
                Padding(
                  padding: EdgeInsets.only(bottom: 10.r),
                  child: FloatingNavNoticeStrip(notice: widget.notice!),
                ),
              IgnorePointer(
                ignoring: panel != null,
                child: Opacity(
                  opacity: panel != null ? 0.26 : 1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Closed (Ray 2026-12-07): not tapped and nothing
                      // typed, the leading buttons hide and the placeholder
                      // shares one row with the right-hand buttons. A tap
                      // opens it: the field takes the upper row and the
                      // leading buttons come back below.
                      if (_collapsed)
                        Row(
                          children: [
                            if (input != null && !input.enabled)
                              Padding(
                                padding: EdgeInsets.only(right: 8.r),
                                child: Icon(
                                  Remix.lock_line,
                                  size: 17.r,
                                  color: AppStyle.white.withOpacity(0.42),
                                ),
                              ),
                            Expanded(
                              child: TextField(
                                key: _fieldKey,
                                controller: _controller,
                                focusNode: _focus,
                                enabled: enabled,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _submit(),
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  color: AppStyle.white,
                                ),
                                cursorColor: AppStyle.primary,
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: input?.placeholder ?? '',
                                  hintStyle: TextStyle(
                                    fontSize: 15.sp,
                                    color: AppStyle.white.withOpacity(0.45),
                                  ),
                                ),
                              ),
                            ),
                            for (final action in widget.actions)
                              _NavActionButton(action: action, compact: true),
                            // Send joins the control row rather than sitting
                            // inside the text, so the block keeps clean lines.
                            if (enabled && _hasText)
                              _NavActionButton(
                                compact: true,
                                action: FloatingNavAction(
                                  icon: Remix.arrow_up_line,
                                  label: input.placeholder,
                                  active: true,
                                  onTap: _submit,
                                ),
                              ),
                          ],
                        )
                      else ...[
                        Row(
                          children: [
                            if (input != null && !input.enabled)
                              Padding(
                                padding: EdgeInsets.only(right: 8.r),
                                child: Icon(
                                  Remix.lock_line,
                                  size: 17.r,
                                  color: AppStyle.white.withOpacity(0.42),
                                ),
                              ),
                            Expanded(
                              child: TextField(
                                key: _fieldKey,
                                controller: _controller,
                                focusNode: _focus,
                                enabled: enabled,
                                minLines: 1,
                                maxLines: 4,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _submit(),
                                style: TextStyle(
                                  fontSize: 15.sp,
                                  color: AppStyle.white,
                                ),
                                cursorColor: AppStyle.primary,
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                  hintText: input?.placeholder ?? '',
                                  hintStyle: TextStyle(
                                    fontSize: 15.sp,
                                    color: AppStyle.white.withOpacity(0.45),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 14.h),
                        Row(
                          children: [
                            if (widget.leading != null) widget.leading!,
                            if (widget.target != null) ...[
                              SizedBox(width: 8.r),
                              _TargetChip(target: widget.target!),
                            ],
                            for (final action in widget.leadingActions)
                              _NavActionButton(action: action, compact: true),
                            const Spacer(),
                            for (final action in widget.actions)
                              _NavActionButton(action: action, compact: true),
                            // Send joins the control row rather than sitting
                            // inside the text, so the block keeps clean lines.
                            if (enabled && _hasText)
                              _NavActionButton(
                                compact: true,
                                action: FloatingNavAction(
                                  icon: Remix.arrow_up_line,
                                  label: input.placeholder,
                                  active: true,
                                  onTap: _submit,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The target chip — a small pill naming what the bar is pointed at.
/// Deliberately a pill among circles: it carries a word rather than a
/// symbol, and it changes what the surface is FOR rather than performing
/// an action.
class _TargetChip extends StatelessWidget {
  final FloatingNavTarget target;

  const _TargetChip({required this.target});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: target.onTap != null,
      label: target.label,
      child: Material(
        color: _controlFill,
        borderRadius: BorderRadius.circular(100.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(100.r),
          onTap: target.onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.r, vertical: 9.r),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (target.icon != null) ...[
                  Icon(target.icon, size: 15.r, color: AppStyle.white),
                  SizedBox(width: 5.r),
                ],
                Text(
                  target.label,
                  style: TextStyle(fontSize: 12.sp, color: AppStyle.white),
                ),
                if (target.onTap != null) ...[
                  SizedBox(width: 3.r),
                  Icon(
                    Remix.arrow_down_s_line,
                    size: 15.r,
                    color: AppStyle.white.withOpacity(0.6),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One round control. [compact] is the composer's tighter spacing — in the
/// button-only pill each control keeps a tab's footprint so the bar holds
/// its rhythm when it swaps modes.
class _NavActionButton extends StatelessWidget {
  final FloatingNavAction action;
  final bool compact;

  /// Renders this emoji in place of [FloatingNavAction.icon] — the
  /// reactions button wearing whatever was last sent.
  final String? emoji;

  /// The bar's OWN long press for this control, which wins over the
  /// action's [FloatingNavAction.onLongPress]: the reactions button uses it
  /// to reopen the emoji picker, and that is the bar's behaviour rather than
  /// the caller's.
  final VoidCallback? onLongPress;

  /// Overrides [compact]'s default leading-edge gap. The tablet-mode
  /// side rail stacks its controls vertically, so its gap is above the
  /// button, not beside it. Null keeps the row spacing exactly as it was.
  final EdgeInsetsGeometry? margin;

  const _NavActionButton({
    required this.action,
    this.compact = false,
    this.emoji,
    this.onLongPress,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = action.enabled;
    final Color fill;
    if (action.color != null) {
      fill = action.color!;
    } else if (action.danger) {
      fill = AppStyle.red;
    } else if (action.active) {
      fill = AppStyle.primary;
    } else {
      // Solid and a step DARKER than the block it sits on, the way the
      // reference composer's buttons are — an outlined translucent circle
      // disappears against a dark surface.
      fill = compact ? _controlFill : AppStyle.white.withOpacity(0.12);
    }

    final text = action.text;
    final button = Material(
      color: fill,
      shape: text != null
          ? StadiumBorder(
              side:
                  action.color != null ||
                      action.danger ||
                      action.active ||
                      compact
                  ? BorderSide.none
                  : BorderSide(color: AppStyle.white.withOpacity(0.22)),
            )
          : action.color != null || action.danger || action.active || compact
          ? const CircleBorder()
          : CircleBorder(
              side: BorderSide(color: AppStyle.white.withOpacity(0.22)),
            ),
      child: InkWell(
        customBorder: text != null
            ? const StadiumBorder()
            : const CircleBorder(),
        onTap: enabled ? action.onTap : null,
        onLongPress: enabled ? (onLongPress ?? action.onLongPress) : null,
        child: Padding(
          padding: text != null
              ? EdgeInsets.symmetric(horizontal: 12.r, vertical: 9.r)
              : EdgeInsets.all(9.r),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (text != null && emoji == null)
                SizedBox(
                  height: 22.r,
                  child: Center(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: enabled
                            ? AppStyle.white
                            : AppStyle.white.withOpacity(0.38),
                      ),
                    ),
                  ),
                )
              else if (emoji != null)
                SizedBox(
                  width: 22.r,
                  height: 22.r,
                  child: Center(
                    child: Text(emoji!, style: TextStyle(fontSize: 17.sp)),
                  ),
                )
              else
                Icon(
                  action.icon,
                  size: 22.r,
                  color: enabled
                      ? AppStyle.white
                      : AppStyle.white.withOpacity(0.38),
                ),
              // Locked: the control is visibly present and visibly off, so
              // a student can see the feature exists rather than hunt for a
              // button that was removed.
              if (action.locked)
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    padding: EdgeInsets.all(2.r),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppStyle.bottomNavigationBarColor,
                    ),
                    child: Icon(
                      Remix.lock_fill,
                      size: 10.r,
                      color: AppStyle.white.withOpacity(0.7),
                    ),
                  ),
                ),
              if (action.badgeCount > 0 && !action.locked)
                Positioned(
                  right: -4,
                  top: -4,
                  child: Container(
                    padding: EdgeInsets.all(4.r),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppStyle.red,
                    ),
                    child: Text(
                      '${action.badgeCount}',
                      style: TextStyle(
                        fontSize: 9.sp,
                        height: 1,
                        color: AppStyle.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: action.label,
      child: Tooltip(
        message: action.label,
        child: compact
            ? Padding(
                padding: margin ?? EdgeInsets.only(left: 8.r),
                child: button,
              )
            : SizedBox(
                width: 60.w,
                child: Center(child: button),
              ),
      ),
    );
  }
}

/// The emoji strip the reactions button opens — its own small pill, same
/// blur and housing as the bar it sits on, sized to its contents.
class _ReactionStrip extends StatelessWidget {
  final List<String> emojis;
  final bool enabled;
  final ValueChanged<String> onReact;

  const _ReactionStrip({
    required this.emojis,
    required this.enabled,
    required this.onReact,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: BlurWrap(
        radius: BorderRadius.circular(100.r),
        child: Container(
          decoration: BoxDecoration(
            color: AppStyle.bottomNavigationBarColor.withOpacity(0.3),
            borderRadius: BorderRadius.all(Radius.circular(100.r)),
          ),
          padding: EdgeInsets.symmetric(horizontal: 8.r, vertical: 6.r),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final emoji in emojis)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: enabled ? () => onReact(emoji) : null,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 7.r,
                      vertical: 4.r,
                    ),
                    child: Opacity(
                      opacity: enabled ? 1 : 0.35,
                      child: Text(emoji, style: TextStyle(fontSize: 20.sp)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The person's picture as the pill's last entry ([FloatingNavProfile]).
///
/// The customer app's original profile entry (paas_customer main_page.dart
/// before the 2026-08-24 re-fork): a 40px circle, ringed in the brand colour
/// while active and transparent otherwise. Never collapses on scroll, as the
/// original did not: it is how a signed-out viewer finds sign-in.
class _ProfileEntry extends StatelessWidget {
  final FloatingNavProfile profile;

  const _ProfileEntry({required this.profile});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: profile.active,
      label: profile.label,
      child: Tooltip(
        message: profile.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: profile.onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6.r),
            child: Container(
              width: 40.r,
              height: 40.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: profile.active
                      ? AppStyle.primary
                      : AppStyle.transparent,
                  width: 2.r,
                ),
              ),
              // A 2px gap of pill colour between ring and picture, so the
              // ring reads even when the picture is the brand colour too
              // (Ray, 2026-12-09: the Sticks profile looked unlit).
              alignment: Alignment.center,
              child: UserAvatar(user: profile.user, size: 32.r),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round button beside the pill ([FloatingNavTabsMode.companion]).
///
/// The customer app's original cart button (paas_customer main_page.dart
/// before the 2026-08-24 re-fork): a 56px near-black circle 8px right of the
/// pill, white icon, the count in a badge at its top right.
class _CompanionButton extends StatelessWidget {
  final FloatingNavAction action;

  const _CompanionButton({required this.action});

  @override
  Widget build(BuildContext context) {
    final enabled = action.enabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: action.label,
      child: Tooltip(
        message: action.label,
        child: Padding(
          padding: EdgeInsets.only(left: 8.r),
          child: Material(
            color: action.color ?? const Color.fromRGBO(0, 0, 0, 0.8),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: enabled ? action.onTap : null,
              onLongPress: enabled ? action.onLongPress : null,
              child: SizedBox(
                width: 56.r,
                height: 56.r,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      action.icon,
                      size: 24.r,
                      color: enabled
                          ? AppStyle.white
                          : AppStyle.white.withValues(alpha: 0.38),
                    ),
                    if (action.badgeCount > 0)
                      Positioned(
                        top: 9.r,
                        right: 8.r,
                        child: Badge(label: Text('${action.badgeCount}')),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A notice inside the floating nav: in the tab pill above the tabs
/// ([FloatingNavTabsMode.notice]) or at the top of the chat box
/// ([FloatingNavControlsMode.notice]).
///
/// RULE (Ray, 2026-12-06): a warning takes ONE line. A short message with
/// the number in it ("Storage 86% full", "Subscription due"), then the
/// action and the cross on the same row. A longer message ends in an
/// ellipsis; it never wraps.
class FloatingNavNoticeStrip extends StatelessWidget {
  final FloatingNavNotice notice;

  const FloatingNavNoticeStrip({super.key, required this.notice});

  @override
  Widget build(BuildContext context) {
    // The chip look (Ray, 2026-12-11, render approved): a light surface
    // inside the nav, like a reply quote. A warning shows an amber icon on
    // the left and its action in amber; the text stays dark.
    const amber = Color(0xFFB45309); // amber 700
    const ink = Color(0xFF1A1A1A);
    // A plain notice's fill (the update download) is ink on a light page;
    // on a dark page ink would melt into the nav around the chip, so it
    // fills a mid grey there that still carries white text (Ray 2026-12-18).
    final dark = Theme.of(context).brightness == Brightness.dark;
    // A limit turns from amber to red as it nears full (Ray 2026-12-11).
    final accent = !notice.warning
        ? (notice.fill != null && dark ? const Color(0xFF52525B) : ink)
        : notice.fill == null
            ? amber
            : Color.lerp(amber, const Color(0xFFB91C1C), ((notice.fill! - 0.8) / 0.15).clamp(0.0, 1.0))!;
    // The nav floats over the page outside any Scaffold, so the notice
    // brings its own Material: without it the buttons throw "No Material
    // widget found".
    return Material(
      type: MaterialType.transparency,
      child: Container(
        key: const ValueKey('floating_nav.notice'),
        constraints: BoxConstraints(minHeight: 40.r),
        decoration: BoxDecoration(
          color: AppStyle.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(14.r),
          gradient: notice.fill == null
              ? null
              : LinearGradient(
                  // A solid fill up to the level (amber, red near full), then
                  // a lighter band just past it, as if it tried to fill
                  // further (Ray 2026-12-11).
                  colors: [accent, accent, _filled(accent, 0.35), _filled(accent, 0.35), AppStyle.white, AppStyle.white],
                  stops: [0, _f(notice.fill!), _f(notice.fill!), _f(notice.fill! + 0.02), _f(notice.fill! + 0.02), 1],
                ),
        ),
        // Whatever lies over the solid fill is drawn white, cut exactly at
        // the fill's edge, so a word half over the fill stays readable at
        // every level (Ray 2026-12-18: in dark mode "Downloading" vanished
        // into the dark fill until 55%). The mask spans the whole chip, the
        // same box the fill's gradient spans, so the two edges meet.
        child: _OnFill(
          fill: notice.fill,
          child: Padding(
            padding: EdgeInsetsDirectional.only(
              start: 12.r,
              end: notice.onDismiss == null ? 6.r : 0,
              top: 2.r,
              bottom: 2.r,
            ),
            child: Row(
              children: [
                if (notice.warning) ...[
                  Icon(Remix.error_warning_line, size: 18.r, color: accent),
                  SizedBox(width: 8.r),
                ],
                Expanded(
                  child: Text(
                    notice.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // A notice with no button or close reads centred (Ray 2026-12-11).
                    textAlign: notice.actionLabel == null && notice.onDismiss == null ? TextAlign.center : TextAlign.start,
                    style: TextStyle(
                      color: ink,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (notice.actionLabel != null)
                  TextButton(
                    key: const ValueKey('floating_nav.notice.action'),
                    onPressed: notice.onAction,
                    style: TextButton.styleFrom(
                      foregroundColor: notice.warning ? accent : ink,
                      padding: EdgeInsets.symmetric(horizontal: 8.r),
                      minimumSize: Size(0, 32.r),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      notice.actionLabel!,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (notice.onDismiss != null)
                  IconButton(
                    key: const ValueKey('floating_nav.notice.dismiss'),
                    onPressed: notice.onDismiss,
                    icon: Icon(Remix.close_line, size: 18.r, color: ink),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints [child] white wherever it lies over the first [fill] of its width
/// and leaves it as it is beyond, with a hard edge at [fill]. Null or zero
/// [fill] draws [child] untouched. Left to right in every language, as the
/// fill itself is.
class _OnFill extends StatelessWidget {
  final double? fill;
  final Widget child;

  const _OnFill({required this.fill, required this.child});

  @override
  Widget build(BuildContext context) {
    final f = fill;
    if (f == null || f <= 0) return child;
    return ShaderMask(
      // srcATop keeps the child's own shape and alpha and lays the mask's
      // colour over it: white over the fill, nothing (so the child's own
      // colour) past it.
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) => LinearGradient(
        colors: const [AppStyle.white, AppStyle.white, Color(0x00FFFFFF), Color(0x00FFFFFF)],
        stops: [0, _f(f), _f(f), 1],
      ).createShader(bounds),
      child: child,
    );
  }
}

/// The battery fill: the accent lightly over white, opaque.
Color _filled(Color accent, double a) => Color.alphaBlend(accent.withValues(alpha: a), AppStyle.white);
double _f(double v) => v.clamp(0.0, 1.0);

/// Reports only [floor] as its intrinsic width, so the tab pill's
/// [IntrinsicWidth] sizes to the tabs and a notice inside never widens a
/// normal pill. Only a pill narrower than [floor] (one or two tabs) widens,
/// so the message, action and cross still fit on one line.
class _NoIntrinsicWidth extends SingleChildRenderObjectWidget {
  final double floor;

  const _NoIntrinsicWidth({required this.floor, super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderNoIntrinsicWidth(floor);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderNoIntrinsicWidth renderObject,
  ) => renderObject.floor = floor;
}

class _RenderNoIntrinsicWidth extends RenderProxyBox {
  _RenderNoIntrinsicWidth(this._floor);

  double _floor;
  set floor(double value) {
    if (value == _floor) return;
    _floor = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicWidth(double height) => _floor;

  @override
  double computeMaxIntrinsicWidth(double height) => _floor;
}
