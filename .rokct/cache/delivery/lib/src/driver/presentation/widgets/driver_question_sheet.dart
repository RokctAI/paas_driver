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

import 'package:base_sdk/src/presentation/components/app_sheet.dart';

/// A yes/no question for the driver, drawn with base_sdk's shared sheet
/// (Ray: no AlertDialogs, no plain showDialog questions). Resolves true only
/// on [yes]; [no], or a drag or tap away, resolves false. The keys sit on the
/// root and on both buttons so the flows can be driven in tests.
Future<bool> askDriverQuestion(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? sub,
  required String yes,
  required String no,
  Key? rootKey,
  Key? yesKey,
  Key? noKey,
}) async {
  final answer = await showAppSheet<bool>(
    context,
    (ctx) => Column(
      key: rootKey,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHead(icon: icon, title: title, sub: sub),
        AppSheetButton(yes, key: yesKey, onTap: () => Navigator.pop(ctx, true)),
        const SizedBox(height: 10),
        AppSheetButton(
          no,
          key: noKey,
          kind: AppSheetButtonKind.outline,
          onTap: () => Navigator.pop(ctx, false),
        ),
      ],
    ),
  );
  return answer == true;
}
