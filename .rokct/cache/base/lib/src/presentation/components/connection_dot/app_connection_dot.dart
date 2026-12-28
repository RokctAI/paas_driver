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

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../../services/app_helpers.dart';
import '../../../services/tr_keys.dart';
import '../../theme/app_style.dart';
import '../app_sheet.dart' show AppSheetLook;

/// Whether the app can reach the server, without words, for every app
/// (queue item 162; first built in the Sticks app): a still green dot while
/// it can, a red one that blinks while it cannot. Beside it, how many
/// messages wait to be sent, when any do. Screen readers hear it in words.
/// With animations turned off the red dot stays still.
class AppConnectionDot extends StatefulWidget {
  /// Whether the server can be reached now.
  final ValueListenable<bool> online;

  /// How many messages wait to be sent; none shown when null or 0.
  final ValueListenable<int>? waiting;

  /// The dot while online; base's green when null.
  final Color? onColor;

  /// Overrides the theme's look (red from its alert, rim from its card,
  /// count from its soft colour).
  final AppSheetLook? look;

  /// The app's own word reader; base's getTranslation by default.
  final String Function(String key)? translate;

  /// The dot's keys: [keyPrefix] on the whole, `[keyPrefix].on` or
  /// `[keyPrefix].off` on the dot.
  final String keyPrefix;

  const AppConnectionDot({
    super.key,
    required this.online,
    this.waiting,
    this.onColor,
    this.look,
    this.translate,
    this.keyPrefix = 'connection',
  });

  @override
  State<AppConnectionDot> createState() => _AppConnectionDotState();
}

class _AppConnectionDotState extends State<AppConnectionDot> with SingleTickerProviderStateMixin {
  late final AnimationController _blink =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  void _follow(bool online, bool still) {
    if (online || still) {
      if (_blink.isAnimating) _blink.stop();
      _blink.value = 1;
    } else if (!_blink.isAnimating) {
      _blink.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.translate ?? AppHelpers.getTranslation;
    final l = widget.look ?? AppSheetLook.of(context);
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final waitingTo = widget.waiting;
    final prefix = widget.keyPrefix;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.online, if (waitingTo != null) waitingTo]),
      builder: (context, _) {
        final online = widget.online.value;
        final waiting = waitingTo?.value ?? 0;
        // Started or stopped after the frame, not while building it.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _follow(online, still);
        });
        return Semantics(
          key: ValueKey(prefix),
          label: [
            online ? t(TrKeys.online) : t(TrKeys.offline),
            if (waiting > 0) t(TrKeys.connectionXWaitingToSend).replaceAll('{0}', '$waiting'),
          ].join(', '),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            FadeTransition(
              opacity: Tween<double>(begin: .25, end: 1).animate(_blink),
              child: Container(
                key: ValueKey(online ? '$prefix.on' : '$prefix.off'),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: online ? (widget.onColor ?? AppStyle.green) : l.alert,
                  shape: BoxShape.circle,
                  border: Border.all(color: l.card, width: 1.2),
                ),
              ),
            ),
            if (waiting > 0)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                // Heard once, in the label's words, not again as a bare number.
                child: ExcludeSemantics(child: Text('$waiting', key: ValueKey('$prefix.waiting'), style: l.label(10.5, l.soft))),
              ),
          ]),
        );
      },
    );
  }
}
