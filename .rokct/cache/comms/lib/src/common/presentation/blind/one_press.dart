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

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:remixicon/remixicon.dart';

import 'blind_mode.dart';
import 'blind_words.dart';
import 'one_press_words.dart';

/// One press: the app as the phone's assistant app, so holding the phone's
/// assistant button opens it from any other app. First built in the Sticks
/// app (Ray, 2026-12-11); moved here beside blind mode on 2026-12-22 for any
/// app with someone to talk to (Ray: "Bible I think will use it"). Android
/// only. What an app adds to use it is in AGENTS.md here.

/// Off unless the app switches it on for itself, as blind mode is: a phone
/// has one assistant app, so an app only asks for it when it means to.
bool onePressSwitchedOn = false;

/// Whether the app offers one press here: switched on, and on Android.
bool get onePressOffered => onePressSwitchedOn && !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// The phone's side of one press (the shell's OnePressBridge.kt). Until the
/// app switches one press on, and off Android, every call is a quiet no.
class OnePress {
  OnePress._();

  static const _ch = MethodChannel('rokct.comms_sdk/one_press');
  static const assistAction = 'android.intent.action.ASSIST';

  /// True when the phone's assistant button opened the app. Answers once
  /// for each press.
  static Future<bool> launched() async {
    if (!onePressOffered) return false;
    try {
      return await _ch.invokeMethod<String>('launchAction') == assistAction;
    } catch (_) {
      return false;
    }
  }

  /// Opens the phone's assistant setting, where the person picks the app.
  /// False when the phone opened no settings page.
  static Future<bool> openSettings() => _ask('openAssistSettings');

  /// True when the app is already the phone's assistant app, so one press
  /// works. False when the phone cannot tell.
  static Future<bool> isAssistant() => _ask('isAssistant');

  static Future<bool> _ask(String method) async {
    if (!onePressOffered) return false;
    try {
      return await _ch.invokeMethod<bool>(method) ?? false;
    } catch (_) {
      return false;
    }
  }
}

/// Blind mode's first step (Ray, 2026-12-19: "When setting up blind mode
/// also setup one press"). Turning blind mode on walks the person into one
/// press before blind mode starts, so holding the phone's assistant button
/// brings up who they talk to from any app. They cannot see the screen, so
/// every step is said aloud and the keys are blind mode's: volume down opens
/// Android's assistant setting (or a tap anywhere), volume up says it again,
/// holding both for three seconds skips. Android needs the person to choose
/// the app themselves, so this opens the setting and, when they come back,
/// checks whether the app is now the assistant.
///
/// The app shows it while [BlindModeSetting.onePressPending].
class BlindOnePressScreen extends StatefulWidget {
  /// The name of who blind mode talks to. Null when they are gone: the step
  /// ends without a word and blind mode itself turns off and says so.
  final Future<String?> Function() who;

  /// The app's own name, as the phone's assistant list shows it.
  final String appName;

  /// Where in the app one press can be set up later, said on a skip.
  final String laterIn;

  /// Done, skipped or nobody there: clear the step, so blind mode starts.
  final Future<void> Function() onDone;

  /// The phone's own voice, used when no screen reader is on; false when it
  /// has none. Without it the words go out as an announcement.
  final Future<bool> Function(String words)? voice;

  final BlindLook look;
  final String Function(String key)? translate;

  const BlindOnePressScreen({
    super.key,
    required this.who,
    required this.appName,
    required this.laterIn,
    required this.onDone,
    this.voice,
    this.look = const BlindLook(),
    this.translate,
  });

  @override
  State<BlindOnePressScreen> createState() => BlindOnePressScreenState();
}

class BlindOnePressScreenState extends State<BlindOnePressScreen> with WidgetsBindingObserver {
  String _name = '';
  bool _started = false, _opened = false, _done = false;
  final _down = <LogicalKeyboardKey>{};
  final _focus = FocusNode();
  Timer? _skip;

  String _t(String key, [List<Object?> args = const []]) => blindText(key, args, widget.translate);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    unawaited(_welcome());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _skip?.cancel();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _welcome() async {
    try {
      final name = await widget.who();
      if (name == null) {
        _done = true;
        if (mounted) await widget.onDone();
        return;
      }
      _name = name;
    } catch (_) {}
    if (!mounted) return;
    setState(() {});
    // Set up already (by hand, or on another visit): straight to blind mode.
    if (await OnePress.isAssistant()) return _finish(_t(OnePressWords.done, [_name]));
    await _say(_intro);
  }

  String get _intro => _t(OnePressWords.intro, [_name, widget.appName]);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_back());
  }

  /// Back from Android's settings: did they pick the app?
  Future<void> _back() async {
    if (_done || !mounted) return;
    if (await OnePress.isAssistant()) return _finish(_t(OnePressWords.done, [_name]));
    if (_opened) await _say(_t(OnePressWords.notYet, [widget.appName]));
  }

  /// Opens Android's assistant setting, after saying what to choose there.
  Future<void> open() async {
    if (_done) return;
    HapticFeedback.heavyImpact();
    await _say(_t(OnePressWords.opening, [widget.appName]));
    if (!mounted) return;
    final ok = await OnePress.openSettings();
    _opened = ok;
    if (!ok) await _say(_t(OnePressWords.askSomeone, [widget.appName]));
  }

  Future<void> again() => _say(_intro);

  Future<void> skip() => _finish(_t(OnePressWords.skipped, [widget.laterIn]));

  /// Says [last], then hands over to blind mode, which greets the person.
  Future<void> _finish(String last) async {
    if (_done) return;
    _done = true;
    await _say(last);
    if (!mounted) return;
    await widget.onDone();
  }

  /// Said aloud: through TalkBack when it is on (so the two voices never
  /// talk over each other), else through the phone's own voice. Completes
  /// about when the words have been said.
  Future<void> _say(String words) async {
    final hook = BlindSession.sayHook;
    if (hook != null) return hook(words);
    final reader = MediaQuery.maybeOf(context)?.accessibleNavigation ?? false;
    final voice = widget.voice;
    if (!reader && voice != null && await voice(words)) return;
    // ignore: deprecated_member_use
    await SemanticsService.announce(words, TextDirection.ltr);
    // TalkBack does not say when it has finished: about 15 letters a second.
    await Future<void>.delayed(Duration(milliseconds: 65 * words.length));
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    final k = e.logicalKey;
    if (k != LogicalKeyboardKey.audioVolumeUp && k != LogicalKeyboardKey.audioVolumeDown) return KeyEventResult.ignored;
    if (e is KeyDownEvent) {
      _down.add(k);
      if (_down.length == 2) {
        unawaited(_say(_t(OnePressWords.skipHold)));
        _skip = Timer(BlindSession.leaveHold, () => unawaited(skip()));
      }
    } else if (e is KeyUpEvent) {
      final both = _down.length == 2;
      _down.remove(k);
      _skip?.cancel();
      if (both || _down.isNotEmpty) return KeyEventResult.handled;
      unawaited(k == LogicalKeyboardKey.audioVolumeDown ? open() : again());
    }
    return KeyEventResult.handled;
  }

  TextStyle _head(double size, Color color, FontWeight w, {double? height}) =>
      widget.look.heading.copyWith(fontSize: size, color: color, fontWeight: w, height: height);

  TextStyle _body(double size, Color color, {double? height}) =>
      widget.look.body.copyWith(fontSize: size, color: color, fontWeight: FontWeight.w600, height: height);

  Widget _step(String n, String what) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: widget.look.soft, width: 1.5)),
            child: Text(n, style: _head(15, Colors.white, FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(what, style: _body(19, Colors.white, height: 1.3))),
        ]),
      );

  Widget _keyHint(IconData icon, String key, String what) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(border: Border.all(color: widget.look.soft, width: 1.5), borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 6),
              Text(key, style: _head(15, Colors.white, FontWeight.w800)),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(what, style: _body(18, widget.look.soft))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = widget.look;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _key,
      child: Scaffold(
        backgroundColor: l.background,
        body: Semantics(
          button: true,
          label: _intro,
          onTap: open,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: open,
            child: SafeArea(
              // Scrolls on a short phone instead of cutting the keys off.
              child: LayoutBuilder(builder: (context, c) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight - 36),
                child: IntrinsicHeight(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(RemixIcons.eye_off_line, color: l.topInk, size: 18),
                    const SizedBox(width: 6),
                    Text(_t(BlindWords.mode), style: _head(14, l.topInk, FontWeight.w800)),
                    const Spacer(),
                    Text(_t(OnePressWords.state), style: _head(14, const Color(0xFFB07C00), FontWeight.w800)),
                  ]),
                  const SizedBox(height: 40),
                  Center(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                      child: const Icon(RemixIcons.mic_fill, size: 56, color: Color(0xFF141414)),
                    ),
                  ),
                  const SizedBox(height: 36),
                  Text(_t(OnePressWords.big),
                      key: const ValueKey('blind.press.big'), style: _head(28, l.accent, FontWeight.w900, height: 1.15)),
                  const SizedBox(height: 8),
                  Text(_t(OnePressWords.sub, [_name]), style: _body(19, l.soft)),
                  const SizedBox(height: 20),
                  _step('1', _t(OnePressWords.step1)),
                  _step('2', _t(OnePressWords.step2, [widget.appName])),
                  _step('3', _t(OnePressWords.step3, [widget.appName])),
                  const Spacer(),
                  _keyHint(RemixIcons.volume_down_line, _t(BlindWords.volDown), _t(OnePressWords.open)),
                  _keyHint(RemixIcons.volume_up_line, _t(BlindWords.volUp), _t(BlindWords.kAgain)),
                  const SizedBox(height: 6),
                  Text(_t(OnePressWords.kSkip), style: _body(16, l.soft)),
                  // For a sighted helper: the same skip by touch.
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: const ValueKey('blind.press.skip'),
                      onPressed: () => unawaited(skip()),
                      child: Text(_t(OnePressWords.notNow), style: _head(15, Colors.white, FontWeight.w800)),
                    ),
                  ),
                ]),
              )))),
            ),
          ),
        ),
      ),
    );
  }
}
