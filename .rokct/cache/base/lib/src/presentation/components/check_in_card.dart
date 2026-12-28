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

import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import '../../services/app_helpers.dart';
import '../../services/check_in.dart';
import '../../services/tr_keys.dart';
import 'app_sheet.dart';

/// "How is it going?": a megaphone, the question, a close X and Good / Fine
/// / Bad; after an answer it says thanks. Moved from the Sticks app
/// 2026-12-20 (queue item 150), where it sits under a Stick's newest reply.
/// Its timing is [CheckInRules]; Good or Fine opens [CheckInRating] once
/// ever. Drawn in the app's [AppSheetLook] ([look], else the theme's), so
/// every app gets its own colours and fonts. [onAnswer] gets null when the
/// card is closed.
class CheckInCard extends StatelessWidget {
  final ValueChanged<CheckInAnswer?> onAnswer;

  /// Answered just now: the card only says thanks.
  final bool thanked;

  /// The app's name in "Tell us how {app} is working for you."
  final String appName;

  /// Overrides the theme's look.
  final AppSheetLook? look;

  /// The app's own word reader; base's getTranslation by default.
  final String Function(String key)? translate;

  /// The card's keys: [keyPrefix], `[keyPrefix].close` and
  /// `[keyPrefix].good` / `.fine` / `.bad`.
  final String keyPrefix;

  const CheckInCard({super.key, required this.onAnswer, required this.appName, this.thanked = false, this.look, this.translate, this.keyPrefix = 'check_in'});

  static const _answers = {CheckInAnswer.good: TrKeys.checkInGood, CheckInAnswer.fine: TrKeys.checkInFine, CheckInAnswer.bad: TrKeys.checkInBad};

  @override
  Widget build(BuildContext context) {
    final t = translate ?? AppHelpers.getTranslation;
    final l = look ?? AppSheetLook.of(context);
    return Container(
      key: ValueKey(keyPrefix),
      padding: const EdgeInsets.fromLTRB(18, 14, 8, 16),
      decoration: BoxDecoration(
        color: l.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: l.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(RemixIcons.megaphone_line, size: 20, color: l.ink2),
              const Spacer(),
              if (!thanked)
                IconButton(
                  key: ValueKey('$keyPrefix.close'),
                  tooltip: t(TrKeys.close),
                  visualDensity: VisualDensity.compact,
                  icon: Icon(RemixIcons.close_line, size: 20, color: l.ink2),
                  onPressed: () => onAnswer(null),
                )
              else
                const SizedBox(height: 40),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t(TrKeys.checkInHowIsItGoing), style: l.head(17, l.ink)),
                const SizedBox(height: 6),
                Text(thanked ? t(TrKeys.checkInThanks) : t(TrKeys.checkInLine).replaceAll('{0}', appName), style: l.body(13.5, l.soft).copyWith(height: 1.35)),
                if (!thanked) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [for (final a in CheckInAnswer.values) _Answer(key: ValueKey('$keyPrefix.${a.name}'), label: t(_answers[a]!), look: l, onTap: () => onAnswer(a))],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  final String label;
  final AppSheetLook look;
  final VoidCallback onTap;
  const _Answer({super.key, required this.label, required this.look, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: look.ink2.withValues(alpha: .45)),
          ),
          child: Text(label, style: look.label(14, look.ink)),
        ),
      ),
    );
  }
}
