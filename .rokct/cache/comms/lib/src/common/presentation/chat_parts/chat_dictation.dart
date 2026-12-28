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

import '../blind/blind_mode.dart' show BlindEars;

/// Voice typing for any chat box (queue item 161; first built in the
/// Sticks app): tap the mic and the words fill the line as they are heard,
/// after what was already typed; tap again to stop, or [cancel] to put the
/// line back as it was. One per chat box.
///
/// The ears turn speech into words. An app gives its own (the Sticks app
/// uses the phone's recognizer), so an app without voice typing builds no
/// speech plugin; tests put in a fake.
class ChatDictation extends ChangeNotifier {
  final TextEditingController text;
  final BlindEars Function() _makeEars;
  ChatDictation(this.text, {required BlindEars Function() ears}) : _makeEars = ears {
    _empty = text.text.trim().isEmpty;
    text.addListener(_onText);
  }

  BlindEars? _ears;
  bool _empty = true;
  bool _gone = false;
  String _before = '';

  /// The mic is on.
  bool listening = false;

  /// The line is empty: a chat box shows the mic where send sits.
  bool get empty => _empty;

  /// Gone: [dispose] has run.
  @protected
  bool get gone => _gone;

  void _onText() {
    final e = text.text.trim().isEmpty;
    if (e == _empty) return;
    _empty = e;
    changed();
  }

  /// Tells listeners, unless disposed.
  @protected
  void changed() {
    if (!_gone) notifyListeners();
  }

  /// Starts or stops listening. False when the phone could not listen (no
  /// recognizer, or the microphone refused), so the app can say so.
  Future<bool> toggle() async {
    if (listening) {
      final words = await _ears!.finish();
      listening = false;
      // The last words come with the stop; they go after what was typed
      // before, as the words heard while listening did.
      if (words.isNotEmpty) text.text = _before.isEmpty ? words : '$_before $words';
      changed();
      return true;
    }
    final before = _before = text.text.trim();
    final ok = await (_ears ??= _makeEars()).start((heard) {
      if (!_gone) text.text = before.isEmpty ? heard : '$before $heard';
    });
    if (_gone) return ok;
    listening = ok;
    changed();
    return ok;
  }

  /// Stops listening and puts the line back as it was.
  Future<void> cancel() async {
    await _ears?.cancel();
    listening = false;
    text.text = _before;
    changed();
  }

  @override
  void dispose() {
    _gone = true;
    text.removeListener(_onText);
    if (listening) unawaited(_ears?.cancel());
    super.dispose();
  }
}
