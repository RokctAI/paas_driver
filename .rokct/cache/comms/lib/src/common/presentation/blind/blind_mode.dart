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

import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/bundled_translations.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:remixicon/remixicon.dart';

import 'blind_words.dart';

/// Blind mode (Ray, 2026-11-11; moved out of the Sticks app on 2026-12-20,
/// and to comms_sdk on 2026-12-22, for any app with someone to talk to):
/// one person to talk to, no typing. The person using it cannot see, so everything is said aloud and felt as buzzes; the
/// screen is for a sighted helper. Volume down talks (or cancels), volume
/// up sends (or repeats the last reply); holding both for three seconds
/// leaves. A tap anywhere also talks, so it works with TalkBack's double
/// tap. The app says who is on the other side with a [BlindPartner].

/// Off unless the app switches it on for itself (Ray, 2026-12-20, on the
/// move out of the Sticks app: "I don't know how others will use it"). The
/// Sticks app switches it on; no other app does yet.
bool blindModeSwitchedOn = false;

/// Whether the app offers blind mode here: switched on, and on Android,
/// since it needs volume keys and the phone's speech.
bool get blindModeOffered =>
    blindModeForTests || (blindModeSwitchedOn && !kIsWeb && defaultTargetPlatform == TargetPlatform.android);

/// Tests turn the Android-only offer on.
bool blindModeForTests = false;

/// Turns speech into words for blind mode. Apps give their own (the Sticks
/// app uses the phone's recognizer); tests put in a fake.
abstract class BlindEars {
  /// False when the phone cannot listen (no recognizer, microphone refused).
  Future<bool> start(void Function(String words) heard);

  /// Stops listening and gives back everything heard.
  Future<String> finish();

  Future<void> cancel();
}

/// Ears that can end a sentence by themselves after a pause, used on a
/// call so the person just talks (Ray, 2026-12-10: he had to press after
/// speaking).
abstract class BlindHandsFree {
  void handsFree(Duration pause, void Function() onSilence);
}

/// Ears that can tell whether the phone's own question for the microphone
/// comes up before they can listen. That question makes no sound, so blind
/// mode says it (agent queue item 234).
abstract class BlindEarsAsk {
  Future<bool> willAsk();
}

enum BlindState { ready, listening, working, reply, ask, asleep, problem }

/// One answer to a [BlindAsk], said by its [label].
class BlindChoice {
  final String key;
  final String label;

  /// The yes: picked when the person says "yes", "ok", "go ahead".
  final bool primary;
  const BlindChoice({required this.key, required this.label, this.primary = false});
}

/// A question from the other side, read out with its choices.
class BlindAsk {
  final String id;
  final String question;
  final List<BlindChoice> choices;

  /// The choice a spoken "no" picks; else the last that is not [primary].
  final String? skipKey;

  /// The ask needs typing (a password, card or login): left for a sighted
  /// helper on the screen.
  final bool needsHelper;
  const BlindAsk({required this.id, required this.question, this.choices = const [], this.skipKey, this.needsHelper = false});
}

/// A reply from the other side. [text] is plain words (shown and said);
/// [raw] is what the app keeps, for its own voice.
class BlindReply {
  final String id;
  final String text;
  final String raw;
  const BlindReply({required this.id, required this.text, String? raw}) : raw = raw ?? text;
}

/// Who blind mode talks to. The app fills this in (in the Sticks app, one
/// Stick); everything else is blind mode's own.
abstract class BlindPartner {
  /// Said aloud: "You are talking to {name}". Set by [open].
  String get name;

  /// Fires when something new may have arrived. Blind mode also looks every
  /// 5 s while it waits for a reply.
  Listenable? get changes => null;

  /// Loads who this is. False when they are gone: blind mode turns off.
  Future<bool> open();

  /// The last thing they said, or null.
  Future<BlindReply?> lastReply();

  /// A question they are waiting on an answer to, or null.
  Future<BlindAsk?> ask();

  Future<void> send(String words);

  Future<void> answer(BlindAsk ask, BlindChoice choice);

  /// Says [reply] in their own voice; false leaves it to blind mode (a
  /// screen-reader announcement). [call]: on a call from a chat, where
  /// nobody may be looking at the screen.
  Future<bool> say(BlindReply reply, {required bool call}) async => false;

  /// Stops their voice, when the person starts talking.
  Future<void> stopSpeaking() async {}

  /// On a call, said first instead of the blind mode welcome.
  String? get callGreeting => null;

  /// Blind mode starts: a phone call, a service that keeps listening with
  /// the screen off. [onEnded]: the call was hung up from outside.
  Future<void> started({required void Function() onEnded}) async {}

  /// Blind mode ends (screen closed).
  Future<void> ended() async {}

  /// The person left blind mode: turn it off (the setting, the server).
  Future<void> turnOff();
}

/// The one Stick, client or helper an app has blind mode talk to, kept on
/// the phone. Set, the app opens on blind mode ([BlindModeGate]).
class BlindModeSetting extends ChangeNotifier {
  final Map<String, dynamic>? Function() _read;
  final Future<void> Function(Map<String, dynamic>) _write;

  BlindModeSetting(this._read, this._write);

  /// The `LocalStorage.setJson` key the setting lives under.
  static const storageKey = 'blind_mode.v1';

  /// The install's setting, kept in [LocalStorage].
  static final BlindModeSetting local = BlindModeSetting(
    () => LocalStorage.getJson(storageKey),
    (m) => LocalStorage.setJson(storageKey, m),
  );

  /// Held in memory only, for tests and previews.
  factory BlindModeSetting.memory([String? partner]) {
    var record = <String, dynamic>{'partner': partner};
    return BlindModeSetting(() => record, (m) async => record = m);
  }

  String? get partner {
    final v = _read()?['partner'];
    return v is String && v.isNotEmpty ? v : null;
  }

  bool get on => partner != null;

  /// [id]: who to talk to; null turns blind mode off. [onePress]: blind mode
  /// first walks the person into one press ([onePressPending]); turning
  /// blind mode off clears that too.
  Future<void> set(String? id, {bool onePress = false}) async {
    await _write({...?_read(), 'partner': id, _onePress: id != null && onePress});
    notifyListeners();
  }

  static const _onePress = 'one_press_pending';

  /// True while blind mode is on but its one press step (one_press.dart) is
  /// not done or skipped yet. Kept, so a phone that closes the app while the
  /// person is in Android's settings brings them back to the same step.
  bool get onePressPending => on && _read()?[_onePress] == true;

  Future<void> finishOnePress() async {
    await _write({...?_read(), _onePress: false});
    notifyListeners();
  }
}

/// Blind mode's colours and fonts. The colours are its own (dark, high
/// contrast, as in the approved render); an app can give its fonts.
class BlindLook {
  final Color background, topInk, soft, accent, record;
  final TextStyle heading, body;
  const BlindLook({
    this.background = const Color(0xFF0E0F12),
    this.topInk = const Color(0xFF3A3D45),
    this.soft = const Color(0xFFB8BCC6),
    this.accent = const Color(0xFFFFC83D),
    this.record = const Color(0xFFFF4D4D),
    this.heading = const TextStyle(),
    this.body = const TextStyle(),
  });

  /// The ring round the face, by state.
  Color ring(BlindState s) => switch (s) {
        BlindState.listening => record,
        BlindState.working => soft,
        BlindState.reply || BlindState.ask => accent,
        _ => Colors.transparent,
      };
}

/// Blind mode's words: the app's reader, else bundled English for a
/// language that has none.
String blindText(String key, [List<Object?> args = const [], String Function(String key)? translate]) {
  var s = (translate ?? AppHelpers.getTranslation)(key);
  if (s == AppHelpers.humanizeTrKey(key)) s = BundledTranslations.lookup('en', key) ?? s;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i] ?? ''}');
  }
  return s;
}

/// The choice the spoken [words] pick from [ask], or null. Whole words
/// only: "No" must not match inside "I know".
BlindChoice? pickBlindChoice(BlindAsk ask, String words) {
  final w = words.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').trim();
  bool says(List<String> any) => any.any((a) => RegExp('\\b$a\\b').hasMatch(w));
  for (final o in ask.choices) {
    final l = o.label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ').trim();
    if (l.isNotEmpty && RegExp('\\b${RegExp.escape(l)}\\b').hasMatch(w)) return o;
  }
  if (says(['yes', 'yeah', 'yep', 'ok', 'okay', 'sure', 'approve', 'go ahead', 'do it'])) {
    return ask.choices.where((o) => o.primary).firstOrNull ?? ask.choices.firstOrNull;
  }
  if (says(['no', 'nope', 'don t', 'do not', 'stop', 'cancel', 'deny', 'decline'])) {
    return ask.choices.where((o) => o.key == ask.skipKey).firstOrNull ?? ask.choices.where((o) => !o.primary).lastOrNull;
  }
  return null;
}

/// One blind mode conversation: what is heard, sent, answered and said. A
/// [BlindModeScreen] draws it; an app can draw it its own way (the Sticks
/// app's call bar under a chat).
class BlindSession extends ChangeNotifier {
  final BlindPartner partner;
  final BlindEars ears;

  /// Set: a call from a chat. Listens again by itself once the other side
  /// has spoken, and [onHangUp] replaces leaving blind mode.
  final VoidCallback? onHangUp;

  /// The app's name, in the line said when the microphone is refused.
  final String appName;
  final String Function(String key)? translate;

  /// The phone's own voice, used when no screen reader is on; completes when
  /// the words have been said, false when the phone has none. Without it the
  /// words are only an announcement, which a phone without a screen reader
  /// doesn't say (agent queue item 234).
  final Future<bool> Function(String words)? voice;

  BlindSession({required this.partner, required this.ears, this.onHangUp, this.appName = '', this.translate, this.voice});

  /// Tests catch what would be said.
  static void Function(String words)? sayHook;

  static const sleepAfter = Duration(seconds: 60);
  static const leaveHold = Duration(seconds: 3);

  /// Without a connection at the start it looks again this often.
  static const openAgain = Duration(seconds: 10);

  BlindState state = BlindState.ready;
  String heard = '';
  BlindReply? last;
  BlindAsk? pendingAsk;

  /// Seconds listened, and seconds on the call.
  int secs = 0, callSecs = 0;

  final _askedIds = <String>{};
  String? _waitingAfter;
  Timer? _sleep, _tick, _retry, _leave, _clock, _callClock;
  final _down = <LogicalKeyboardKey>{};
  bool _gone = false, _opened = false, _opening = false;

  /// What is being said, one line after the other. The person's next press
  /// starts a new [_turn], and what was still waiting isn't said any more.
  Future<void> _line = Future<void>.value();
  int _turn = 0;

  bool get call => onHangUp != null;
  String get name => partner.name;
  bool get askNeedsHelper => pendingAsk?.needsHelper ?? false;

  String _t(String key, [List<Object?> args = const []]) => blindText(key, args, translate);

  void _notify() {
    if (!_gone) notifyListeners();
  }

  /// Opens: says who this is and how to use it, or on a call greets and
  /// listens.
  Future<void> start() async {
    partner.changes?.addListener(_check);
    await _open();
  }

  /// Without a connection this says that something is wrong, once, and looks
  /// again by itself and at each press (agent queue item 234: it stopped
  /// there without a word, and no press ever started it again).
  Future<void> _open() async {
    if (_opened || _opening || _gone) return;
    _opening = true;
    _retry?.cancel();
    try {
      if (!await partner.open()) {
        // Nobody to talk to any more.
        if (!_gone) await leave();
        return;
      }
      last = await partner.lastReply();
    } catch (_) {
      if (_gone) return;
      if (state == BlindState.ready) {
        _set(BlindState.problem);
        _say(_t(BlindWords.problem));
      }
      _retry = Timer(openAgain, _open);
      return;
    } finally {
      _opening = false;
    }
    if (_gone) return;
    _opened = true;
    if (state == BlindState.problem || state == BlindState.asleep) _set(BlindState.ready);
    await partner.started(onEnded: () {
      if (!_gone) unawaited(leave());
    });
    if (_gone) return;
    _callClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (call) {
        callSecs++;
        _notify();
      }
    });
    if (call) {
      final e = ears;
      if (e is BlindHandsFree) {
        (e as BlindHandsFree).handsFree(const Duration(milliseconds: 1500), () {
          if (!_gone && state == BlindState.listening) unawaited(send());
        });
      }
      // Greets, then listens straight away: no mic press on a call.
      final hello = partner.callGreeting ?? _t(BlindWords.welcome, [name]);
      unawaited(_sayAloud(BlindReply(id: 'call-hello', text: hello)).then((_) => _listenOnCall()));
    } else if (state != BlindState.listening) {
      _say(_t(BlindWords.welcome, [name]));
    }
    _restartSleep();
    await _checkAsk();
  }

  @override
  void dispose() {
    _gone = true;
    partner.changes?.removeListener(_check);
    for (final t in [_sleep, _tick, _retry, _leave, _clock, _callClock]) {
      t?.cancel();
    }
    unawaited(ears.cancel());
    unawaited(partner.ended());
    super.dispose();
  }

  /// Through the screen reader when one is on (two voices would talk over
  /// each other), else in the phone's own voice. On a call only the other
  /// side speaks.
  void _say(String words) {
    final hook = sayHook;
    if (hook != null) return hook(words);
    final own = voice;
    if (own == null || call || WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.accessibleNavigation) {
      return _announce(words);
    }
    final turn = _turn;
    _line = _line.then((_) async {
      if (turn != _turn) return;
      if (!await own(words).catchError((_) => false) && turn == _turn) _announce(words);
    });
  }

  // ignore: deprecated_member_use
  void _announce(String words) => SemanticsService.announce(words, TextDirection.ltr);

  /// The person pressed something: what was being said stops.
  Future<void> _hush() {
    _turn++;
    _line = Future<void>.value();
    return partner.stopSpeaking().catchError((_) {});
  }

  void _buzz(int times) {
    for (var i = 0; i < times; i++) {
      Future<void>.delayed(Duration(milliseconds: 180 * i), HapticFeedback.heavyImpact);
    }
  }

  void _set(BlindState s) {
    if (_gone) return;
    state = s;
    _notify();
    _restartSleep();
  }

  void _restartSleep() {
    _sleep?.cancel();
    if (state == BlindState.listening || state == BlindState.working) return;
    _sleep = Timer(sleepAfter, () {
      if (_gone) return;
      state = BlindState.asleep;
      _notify();
    });
  }

  /// A key or tap while asleep only wakes.
  bool _wake() {
    if (state != BlindState.asleep) return false;
    unawaited(_hush());
    if (!_opened && !_opening) {
      unawaited(_again());
      return true;
    }
    _set(BlindState.ready);
    _buzz(1);
    _say(_t(BlindWords.ready));
    return true;
  }

  Future<void> talk() async {
    if (_wake()) return;
    if (state == BlindState.listening) return cancel();
    // Quiet first, or it would hear itself.
    await _hush();
    if (_gone) return;
    if (!_opened && !_opening) return _again();
    heard = '';
    _buzz(1);
    final asks = await _saysMicQuestion();
    if (_gone) return;
    // A phone that can't listen may say so with an error, too.
    final ok = await ears.start((w) => heard = w).catchError((_) => false);
    if (_gone) return;
    if (!ok) {
      _set(BlindState.problem);
      _say(_t(BlindWords.noMic, [appName]));
      return;
    }
    if (asks) await _hush();
    if (_gone) return;
    secs = 0;
    _clock?.cancel();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_gone || state != BlindState.listening) return _clock?.cancel();
      secs++;
      _notify();
    });
    _set(BlindState.listening);
  }

  /// Says that the phone asks for the microphone now, when it does.
  Future<bool> _saysMicQuestion() async {
    final e = ears;
    if (call || e is! BlindEarsAsk) return false;
    final asks = await (e as BlindEarsAsk).willAsk().catchError((_) => false);
    if (asks && !_gone) _say(_t(BlindWords.micAsk, [appName]));
    return asks;
  }

  /// A press before it could open: it tries again, and says so if it can't.
  Future<void> _again() async {
    _buzz(1);
    _set(BlindState.ready);
    await _open();
  }

  Future<void> cancel() async {
    unawaited(_hush());
    await ears.cancel();
    _set(BlindState.ready);
    _buzz(3);
    _say(_t(BlindWords.cancelled));
  }

  Future<void> send() async {
    final got = await ears.finish();
    final words = got.isEmpty ? heard.trim() : got;
    if (words.isEmpty) {
      _set(BlindState.ready);
      _say(_t(BlindWords.heardNothing));
      return;
    }
    final ask = pendingAsk;
    if (ask != null && !ask.needsHelper) {
      final o = pickBlindChoice(ask, words);
      if (o != null) {
        try {
          await partner.answer(ask, o);
          pendingAsk = null;
          _waitingAfter = last?.id;
          _set(BlindState.working);
          _buzz(2);
          _say(_t(BlindWords.answered, [o.label]));
          _startWaiting();
        } catch (_) {
          _set(BlindState.problem);
          _say(_t(BlindWords.problem));
        }
        return;
      }
      // Not one of the choices: it goes to the other side as words instead.
      pendingAsk = null;
    }
    _waitingAfter = last?.id;
    _set(BlindState.working);
    _buzz(2);
    _say(_t(BlindWords.sent));
    try {
      await partner.send(words);
    } catch (_) {
      _set(BlindState.problem);
      _say(_t(BlindWords.problem));
      return;
    }
    _startWaiting();
  }

  void _startWaiting() {
    _tick?.cancel();
    // Looks for the reply every 5 s (the server may not push it) and
    // ticks every 10 s so the person feels it is still working.
    _tick = Timer.periodic(const Duration(seconds: 5), (t) {
      if (t.tick.isEven) HapticFeedback.selectionClick();
      unawaited(_check());
    });
    unawaited(_check());
  }

  /// Looks for a new reply after one was sent (or while asleep).
  Future<void> _check() async {
    if (_gone || !_opened || state == BlindState.listening) return;
    if (await _checkAsk()) return;
    if (_gone) return;
    final reply = await partner.lastReply().catchError((_) => null);
    if (_gone || reply == null || reply.id == last?.id) return;
    if (state != BlindState.working && state != BlindState.asleep) {
      last = reply;
      return;
    }
    if (_waitingAfter != null && reply.id == _waitingAfter) return;
    _tick?.cancel();
    last = reply;
    _waitingAfter = null;
    _set(BlindState.reply);
    _buzz(1);
    await _speak(reply);
    await _listenOnCall();
  }

  /// A new ask is read out, with its choices; true when one was. Asks
  /// that need typing are left for a sighted helper on the screen.
  Future<bool> _checkAsk() async {
    final c = await partner.ask().catchError((_) => null);
    if (_gone) return false;
    if (c == null) {
      if (pendingAsk != null && state == BlindState.ask) _set(BlindState.ready);
      pendingAsk = null;
      return false;
    }
    if (_askedIds.contains(c.id)) return false;
    _askedIds.add(c.id);
    _tick?.cancel();
    pendingAsk = c;
    _set(BlindState.ask);
    _buzz(2);
    _sayAsk();
    unawaited(_listenOnCall());
    return true;
  }

  void _sayAsk() {
    final c = pendingAsk;
    if (c == null) return;
    if (c.needsHelper) return _say(_t(BlindWords.askHelper, [name, c.question]));
    final names = c.choices.map((o) => o.label).join(', ');
    _say(_t(BlindWords.ask, [name, c.question, names]));
  }

  Future<void> _speak(BlindReply r) async {
    final turn = _turn;
    // After "Sent", not over it.
    await _line;
    if (_gone || turn != _turn) return;
    if (sayHook == null && await partner.say(r, call: call).catchError((_) => false)) return;
    if (_gone || turn != _turn) return;
    _say('$name: ${r.text}');
  }

  /// On a call the line opens again by itself once the other side has spoken.
  Future<void> _listenOnCall() async {
    if (_gone || !call) return;
    if (state == BlindState.listening || state == BlindState.working) return;
    await talk();
  }

  /// Says [r] in the other side's voice, or as an announcement.
  Future<void> _sayAloud(BlindReply r) async {
    if (sayHook == null && await partner.say(r, call: call).catchError((_) => false)) return;
    _say(r.text);
  }

  Future<void> repeat() async {
    if (_wake()) return;
    if (state == BlindState.listening) return send();
    unawaited(_hush());
    if (!_opened && !_opening) return _again();
    if (pendingAsk != null) {
      _set(BlindState.ask);
      return _sayAsk();
    }
    final l = last;
    if (l == null) return _say(_t(BlindWords.noReplyYet));
    _set(BlindState.reply);
    await _speak(l);
  }

  /// The volume keys: down talks, up sends or repeats, both held leave.
  KeyEventResult key(KeyEvent e) {
    final k = e.logicalKey;
    if (k != LogicalKeyboardKey.audioVolumeUp && k != LogicalKeyboardKey.audioVolumeDown) return KeyEventResult.ignored;
    if (e is KeyDownEvent) {
      _down.add(k);
      if (_down.length == 2) {
        unawaited(_hush());
        _say(_t(BlindWords.leaveHold));
        _leave = Timer(leaveHold, leave);
      }
    } else if (e is KeyUpEvent) {
      final both = _down.length == 2;
      // A key pressed before this screen showed (a hold that skipped a
      // step before it) does nothing when let go.
      final had = _down.remove(k);
      _leave?.cancel();
      // Letting go of a two-key hold does nothing else.
      if (!had || both || _down.isNotEmpty) return KeyEventResult.handled;
      k == LogicalKeyboardKey.audioVolumeDown ? talk() : repeat();
    }
    return KeyEventResult.handled;
  }

  Future<void> leave() async {
    final hangUp = onHangUp;
    if (hangUp != null) return hangUp();
    unawaited(_hush());
    _buzz(3);
    _say(_t(BlindWords.left));
    await partner.turnOff();
  }

  /// What the screen shows in this state, as in the approved render.
  ({String top, String big, String? sub, List<(bool, String)> keys}) get look {
    const down = true, up = false;
    return switch (state) {
      BlindState.ready => (
          top: _t(BlindWords.stateReady), big: _t(BlindWords.ready), sub: _t(BlindWords.readySub),
          keys: [(down, _t(BlindWords.kStart)), (up, _t(BlindWords.kHearLast))]),
      BlindState.listening => (
          top: _t(BlindWords.stateListening, ['${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}']),
          big: heard.isEmpty ? _t(BlindWords.listening) : heard, sub: _t(BlindWords.listeningSub),
          keys: [(up, _t(BlindWords.kSend)), (down, _t(BlindWords.kCancel))]),
      BlindState.working => (
          top: _t(BlindWords.stateSent), big: _t(BlindWords.sent), sub: _t(BlindWords.sentSub),
          keys: [(down, _t(BlindWords.kAdd))]),
      BlindState.reply => (
          top: _t(BlindWords.stateSpeaking), big: _t(BlindWords.reply), sub: null,
          keys: [(down, _t(BlindWords.kStopAnswer)), (up, _t(BlindWords.kAgain))]),
      BlindState.ask => (
          top: _t(BlindWords.stateAsk), big: _t(BlindWords.askBig, [name]), sub: pendingAsk?.question,
          keys: askNeedsHelper ? [(up, _t(BlindWords.kAgain))] : [(down, _t(BlindWords.kAnswer)), (up, _t(BlindWords.kAgain))]),
      BlindState.asleep => (
          top: _t(BlindWords.stateAsleep), big: _t(BlindWords.asleep), sub: _t(BlindWords.asleepHint),
          keys: [(down, _t(BlindWords.kWakeTalk)), (up, _t(BlindWords.kWakeHear))]),
      BlindState.problem => (
          top: _t(BlindWords.stateProblem), big: _t(BlindWords.problem), sub: null,
          keys: [(down, _t(BlindWords.kStart))]),
    };
  }
}

/// Blind mode's screen for one [partner]. With [onHangUp] (a call from a
/// chat) [callBuilder] draws the session instead of the full screen.
class BlindModeScreen extends StatefulWidget {
  final BlindPartner partner;
  final BlindEars Function() ears;
  final VoidCallback? onHangUp;
  final Widget Function(BuildContext context, BlindSession session)? callBuilder;
  final BlindLook look;
  final String appName;
  final String Function(String key)? translate;

  /// See [BlindSession.voice].
  final Future<bool> Function(String words)? voice;

  const BlindModeScreen({
    super.key,
    required this.partner,
    required this.ears,
    this.onHangUp,
    this.callBuilder,
    this.look = const BlindLook(),
    this.appName = '',
    this.translate,
    this.voice,
  });

  @override
  State<BlindModeScreen> createState() => BlindModeScreenState();
}

class BlindModeScreenState extends State<BlindModeScreen> {
  late final BlindSession session =
      BlindSession(
          partner: widget.partner, ears: widget.ears(), onHangUp: widget.onHangUp, appName: widget.appName, translate: widget.translate, voice: widget.voice);
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    session.addListener(_changed);
    unawaited(session.start());
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    session.removeListener(_changed);
    session.dispose();
    _focus.dispose();
    super.dispose();
  }

  Widget _keyHint(bool down, String what) {
    final l = widget.look;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(border: Border.all(color: l.soft, width: 1.5), borderRadius: BorderRadius.circular(10)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(down ? RemixIcons.volume_down_line : RemixIcons.volume_up_line, color: Colors.white, size: 20),
            const SizedBox(width: 6),
            Text(blindText(down ? BlindWords.volDown : BlindWords.volUp, const [], widget.translate),
                style: l.heading.copyWith(fontWeight: FontWeight.w800, fontSize: 15, color: Colors.white)),
          ]),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(what, style: l.body.copyWith(fontSize: 18, color: l.soft, fontWeight: FontWeight.w600))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = session;
    final call = widget.callBuilder;
    if (widget.onHangUp != null && call != null) return call(context, s);
    final l = widget.look;
    final look = s.look;
    final ring = l.ring(s.state);
    final asleep = s.state == BlindState.asleep;
    final reply = s.state == BlindState.reply ? s.last?.text : null;
    final topColor = ring == Colors.transparent || ring == l.soft
        ? l.topInk
        : ring == l.accent
            ? const Color(0xFFB07C00)
            : ring;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: (_, e) => s.key(e),
      child: Scaffold(
        backgroundColor: l.background,
        body: Semantics(
          button: true,
          label: [look.big, if (look.sub != null) look.sub!, if (reply != null) reply].join('. '),
          onTap: s.talk,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: s.talk,
            child: LayoutBuilder(builder: (context, c) {
              // The render is drawn on a 390 x 844 phone; keep its proportions.
              final w = c.maxWidth, k = w / 390;
              final d = 900 * k;
              final bottom = c.maxHeight * (asleep ? 250 : 430) / 844;
              const motion = Duration(milliseconds: 600);
              return Stack(children: [
                AnimatedPositioned(
                  duration: motion,
                  curve: Curves.easeInOut,
                  left: (w - d) / 2,
                  top: bottom - d,
                  width: d,
                  height: d,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white, border: Border.all(color: ring, width: 8)),
                  ),
                ),
                AnimatedPositioned(
                  duration: motion,
                  curve: Curves.easeInOut,
                  left: 0,
                  right: 0,
                  top: 0,
                  height: bottom,
                  child: Center(child: CustomPaint(size: Size(220 * k, 160 * k), painter: BlindFace(state: s.state))),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  top: MediaQuery.paddingOf(context).top + 16,
                  child: Row(children: [
                    Icon(RemixIcons.eye_off_line, color: l.topInk, size: 18),
                    const SizedBox(width: 6),
                    Text(blindText(BlindWords.mode, const [], widget.translate),
                        style: l.heading.copyWith(fontWeight: FontWeight.w800, fontSize: 14, color: l.topInk)),
                    const Spacer(),
                    Text(look.top, key: const ValueKey('blind.state'), style: l.heading.copyWith(fontWeight: FontWeight.w800, fontSize: 14, color: topColor)),
                  ]),
                ),
                AnimatedPositioned(
                  duration: motion,
                  curve: Curves.easeInOut,
                  left: 24,
                  right: 24,
                  top: bottom + 26,
                  bottom: 28,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(look.big, key: const ValueKey('blind.big'), style: l.heading.copyWith(fontWeight: FontWeight.w900, fontSize: 28, color: l.accent, height: 1.15)),
                    if (look.sub != null) ...[
                      const SizedBox(height: 8),
                      Text(look.sub!, style: l.body.copyWith(fontSize: 19, color: l.soft, fontWeight: FontWeight.w600)),
                    ],
                    if (reply != null) ...[
                      const SizedBox(height: 6),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Text(reply, style: l.body.copyWith(fontSize: 21, color: Colors.white, height: 1.35, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                    const Spacer(),
                    for (final (down, what) in look.keys) _keyHint(down, what),
                  ]),
                ),
              ]);
            }),
          ),
        ),
      ),
    );
  }
}

/// Opens on blind mode while [partner] gives someone (and the app has
/// switched blind mode on), and on [child] once
/// it is turned off. [blind] builds blind mode for that someone, after the
/// one press step (one_press.dart) in an app that sets that up.
class BlindModeGate extends StatelessWidget {
  final Listenable listenable;
  final String? Function() partner;
  final Widget Function(BuildContext context, String partner) blind;
  final Widget child;
  const BlindModeGate({super.key, required this.listenable, required this.partner, required this.blind, required this.child});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: listenable,
        builder: (context, _) {
          final id = partner();
          // An app that has not switched blind mode on never opens on it.
          return id == null || !(blindModeSwitchedOn || blindModeForTests) ? child : blind(context, id);
        },
      );
}

/// Just the face, as in the render: two eyes and a smile; a flat mouth
/// while listening or working; closed eyes asleep.
class BlindFace extends CustomPainter {
  final BlindState state;
  const BlindFace({required this.state});

  @override
  void paint(Canvas c, Size z) {
    final k = z.width / 220;
    final ink = Paint()..color = const Color(0xFF141414);
    final line = Paint()
      ..color = const Color(0xFF141414)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12 * k
      ..strokeCap = StrokeCap.round;
    if (state == BlindState.asleep) {
      for (final x in [.3, .7]) {
        c.drawPath(
            Path()
              ..moveTo(z.width * x - 22 * k, z.height * .3)
              ..quadraticBezierTo(z.width * x, z.height * .3 + 18 * k, z.width * x + 22 * k, z.height * .3),
            line);
      }
      c.drawLine(Offset(z.width * .44, z.height * .8), Offset(z.width * .56, z.height * .8), line);
      return;
    }
    c.drawCircle(Offset(z.width * .3, z.height * .3), 22 * k, ink);
    c.drawCircle(Offset(z.width * .7, z.height * .3), 22 * k, ink);
    final y = z.height * .78;
    final p = Path()..moveTo(z.width * .36, y);
    if (state == BlindState.listening || state == BlindState.working) {
      p.lineTo(z.width * .64, y);
    } else {
      p.quadraticBezierTo(z.width * .5, y + 30 * k, z.width * .64, y);
    }
    c.drawPath(p, line);
  }

  @override
  bool shouldRepaint(BlindFace old) => old.state != state;
}
