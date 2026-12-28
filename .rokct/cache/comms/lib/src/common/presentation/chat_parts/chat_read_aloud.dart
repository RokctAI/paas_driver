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
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Reads chat messages aloud, one at a time, for any app's chat (queue item
/// 161; first built in the Sticks app, Rakazo 0.26 idea 6, render approved
/// by Ray 2026-12-14): a new one, or [stop], ends the one playing. The app
/// gives the sound, piece by piece (the Sticks app asks its server for the
/// Stick's voice), and draws the bar from [speaking], [paused], [progress],
/// [rate] and [elapsed].
class ChatReadAloud {
  ChatReadAloud._();
  static final instance = ChatReadAloud._();

  /// The message being read aloud, or null.
  final speaking = ValueNotifier<String?>(null);

  /// Read-aloud speeds the bar steps through.
  static const rates = [1.0, 1.25, 1.5, 2.0];

  /// The speed for reading aloud; kept for the rest of the session.
  final rate = ValueNotifier<double>(1.0);

  /// True while the reading is paused.
  final paused = ValueNotifier<bool>(false);

  /// How far through the message, 0 to 1.
  final progress = ValueNotifier<double>(0);

  final _clock = Stopwatch();

  /// Time spent reading this message, pauses left out.
  Duration get elapsed => _clock.elapsed;

  /// Where the sound plays, asked before each piece. Null plays it the
  /// usual way; an app on a call gives the call's route, so a watch or
  /// earbuds carry it.
  static Future<AudioContext?> Function()? route;

  /// Called by [stop], so an app can end anything else it has speaking
  /// (the Sticks app's phone voice).
  static Future<void> Function()? alsoStop;

  /// Plays the sound of one piece. Tests replace it.
  @visibleForTesting
  static Future<void> Function(Uint8List sound)? player;

  /// The next speed after the current one, back to 1x after the last.
  Future<void> nextRate() async {
    final i = rates.indexOf(rate.value);
    rate.value = rates[(i + 1) % rates.length];
    try {
      await _audio?.setPlaybackRate(rate.value);
    } catch (_) {}
  }

  /// Pauses or goes on with the reading.
  Future<void> togglePause() async {
    final a = _audio;
    if (a == null) return;
    try {
      if (paused.value) {
        await a.resume();
        _clock.start();
      } else {
        await a.pause();
        _clock.stop();
      }
      paused.value = !paused.value;
    } catch (_) {}
  }

  AudioPlayer? _audio;
  int _run = 0;

  /// The piece playing and how many there are, for [progress].
  (int, int) _piece = (0, 1);

  /// Completes when [stop] ends what is playing, so a piece waiting to
  /// finish is let go.
  Completer<void>? _stopped;

  /// Reads message [id] aloud: [pieces] gives the parts to say, or null when
  /// there is no voice to read with; [sound] gives each part's sound.
  /// Returns false when [pieces] gave null; throws when it could not be read.
  Future<bool> read(String id, {required Future<List<String>?> Function() pieces, required Future<Uint8List> Function(String piece) sound}) async {
    await stop();
    final run = ++_run;
    speaking.value = id;
    progress.value = 0;
    paused.value = false;
    _clock
      ..reset()
      ..start();
    try {
      final parts = await pieces();
      if (parts == null) return false;
      for (final (i, piece) in parts.indexed) {
        if (run != _run) return true;
        final s = await sound(piece);
        if (run != _run) return true;
        _piece = (i, parts.length);
        await (player ?? _play)(s);
        if (run == _run) progress.value = (i + 1) / parts.length;
      }
      return true;
    } finally {
      if (run == _run) {
        speaking.value = null;
        _clock.stop();
      }
    }
  }

  Future<void> stop() async {
    final also = alsoStop;
    if (also != null) unawaited(also());
    _run++;
    speaking.value = null;
    paused.value = false;
    _clock.stop();
    final stopped = _stopped;
    _stopped = null;
    if (stopped != null && !stopped.isCompleted) stopped.complete();
    final a = _audio;
    _audio = null;
    if (a != null) {
      try {
        await a.stop();
        await a.dispose();
      } catch (_) {}
    }
  }

  /// Plays from a file: every platform's player takes one.
  Future<void> _play(Uint8List sound) async {
    if (sound.isEmpty) return;
    final head = String.fromCharCodes(sound.take(4));
    final ext = head == 'RIFF' ? 'wav' : (head == 'OggS' ? 'ogg' : 'mp3');
    final file = File('${(await getTemporaryDirectory()).path}/chat_speech_$_run.$ext');
    await file.writeAsBytes(sound, flush: true);
    final a = _audio = AudioPlayer();
    final where = await route?.call();
    if (where != null) await a.setAudioContext(where);
    final stopped = _stopped = Completer<void>();
    // Done when the piece ends, is stopped, or the player fails.
    final done = Future.any([
      a.onPlayerComplete.first,
      stopped.future,
      a.onPlayerStateChanged.firstWhere((s) => s == PlayerState.stopped || s == PlayerState.disposed),
    ]).catchError((_) {});
    final (i, n) = _piece;
    final moved = a.onPositionChanged.listen((at) async {
      final d = await a.getDuration();
      if (d != null && d.inMilliseconds > 0 && identical(_audio, a)) {
        progress.value = (i + (at.inMilliseconds / d.inMilliseconds).clamp(0.0, 1.0)) / n;
      }
    });
    try {
      await a.play(DeviceFileSource(file.path));
      if (rate.value != 1.0) await a.setPlaybackRate(rate.value);
      await done;
    } finally {
      unawaited(moved.cancel());
      if (identical(_stopped, stopped)) _stopped = null;
    }
    if (identical(_audio, a)) {
      _audio = null;
      await a.dispose();
    }
    try {
      await file.delete();
    } catch (_) {}
  }
}
