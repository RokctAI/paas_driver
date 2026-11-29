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
import '../../services/app_rating.dart';
import '../../services/tr_keys.dart';
import 'app_sheet.dart';

/// The app's own rating screen: five stars, then either the store step (4 or
/// 5 stars in a listed app) or a private note. See [AppRating].
class AppRatingSheet extends StatefulWidget {
  const AppRatingSheet({super.key});

  /// On the shared sheet (Ray, 2026-11-29: the old plain sheet was missed).
  static Future<void> show(BuildContext context) =>
      showAppSheet<void>(context, (_) => const AppRatingSheet());

  @override
  State<AppRatingSheet> createState() => _AppRatingSheetState();
}

class _AppRatingSheetState extends State<AppRatingSheet> {
  int _stars = 0;
  final _note = TextEditingController();
  bool _done = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final goStore = AppRating.offersStore();
    await AppRating.save(_stars, comment: _note.text.trim(), wentToStore: goStore);
    if (goStore) await AppRating.openStore();
    if (mounted) setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppHelpers.getTranslation;
    final l = AppSheetLook.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHead(
          icon: _done ? RemixIcons.heart_line : RemixIcons.star_line,
          title: t(_done ? TrKeys.thanksForRating : TrKeys.howIsTheApp),
        ),
        if (!_done) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  key: ValueKey('app_rating_star_$i'),
                  icon: Icon(i <= _stars ? RemixIcons.star_fill : RemixIcons.star_line, color: i <= _stars ? l.ink : l.soft, size: 40),
                  onPressed: () => setState(() => _stars = i),
                ),
            ],
          ),
          if (_stars > 0 && AppRating.asksNote(_stars)) ...[
            const SizedBox(height: 8),
            TextField(
              key: const ValueKey('app_rating_note'),
              controller: _note,
              maxLines: 3,
              style: l.body(14, l.ink),
              decoration: InputDecoration(
                hintText: t(TrKeys.tellUsWhatToFix),
                hintStyle: l.body(14, l.soft),
                filled: true,
                fillColor: l.card,
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: l.rule)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: l.ink, width: 1.5)),
              ),
            ),
          ],
          const SizedBox(height: 16),
          AppSheetButton(
            t(AppRating.offersStore() ? TrKeys.rateInStore : TrKeys.sendFeedback),
            key: const ValueKey('app_rating_send'),
            onTap: _stars == 0 ? null : _send,
          ),
        ] else
          AppSheetButton(t(TrKeys.close), kind: AppSheetButtonKind.outline, onTap: () => Navigator.of(context).pop()),
      ],
    );
  }
}
