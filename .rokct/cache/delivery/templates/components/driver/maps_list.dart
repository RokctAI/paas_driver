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
import 'package:flutter_svg/flutter_svg.dart';
import 'package:map_launcher/map_launcher.dart';
import 'package:remixicon/remixicon.dart';

import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

/// Offers the map apps installed on this phone as a shared sheet (Ray: no
/// ListTile menus in bottom sheets), each with its logo in the round slot, and
/// shows [location] as a marker in the one he picks. Nothing opens when he
/// dismisses the sheet.
Future<void> showMapsChooser(
  BuildContext context, {
  required Coords location,
  required String title,
}) async {
  final List<AvailableMap> maps = await MapLauncher.installedMaps;
  if (!context.mounted) return;
  final AvailableMap? picked = await showAppSheet<AvailableMap>(
    context,
    (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSheetHead(
          icon: Remix.map_2_line,
          title: AppHelpers.getTranslation(TrKeys.viewMap),
        ),
        for (final map in maps)
          AppSheetOption(
            icon: Remix.map_pin_line,
            title: map.mapName,
            leading: SvgPicture.asset(map.icon, width: 32, height: 32),
            onTap: () => Navigator.pop(ctx, map),
          ),
      ],
    ),
  );
  if (picked == null) return;
  await picked.showMarker(coords: location, title: title);
}
