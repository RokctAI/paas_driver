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
import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

/// The "coming soon" notice, in the shared app sheet look (no AlertDialog).
class ComingSoonDialog extends StatelessWidget {
  const ComingSoonDialog({super.key});

  @override
  Widget build(BuildContext context) {
    // The look comes from the inherited theme, so a mode flip restyles it
    // (Ray, 2026-09-19: the sheet must not keep the previous mode's colours).
    final AppSheetLook look = AppSheetLook.of(context);
    return ColoredBox(
      color: look.paper,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSheetHead(
            icon: Remix.time_line,
            title: AppHelpers.getTranslation(TrKeys.comingSoon),
            sub: AppHelpers.getTranslation(TrKeys.featureNotAvailable),
          ),
          AppSheetButton(
            AppHelpers.getTranslation(TrKeys.ok),
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
