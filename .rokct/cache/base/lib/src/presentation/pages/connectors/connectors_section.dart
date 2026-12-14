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

import 'package:base_sdk/src/application/profile/profile_host_capabilities.dart';
import 'package:base_sdk/src/presentation/pages/connectors/connectors_page.dart';
import 'package:base_sdk/src/presentation/pages/profile/profile_section.dart';
import 'package:base_sdk/src/presentation/pages/profile/profile_section_navigator.dart';
import 'package:base_sdk/src/presentation/pages/profile/profile_section_registry.dart';
import 'package:base_sdk/src/presentation/pages/profile/widgets/profile_nav_tile.dart';
import 'package:base_sdk/src/presentation/pages/profile/widgets/profile_section_card.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

/// The profile card that opens [ConnectorsPage]. OPT-IN (Ray 2026-12-08:
/// "any app? even customer app?"): business apps only. Customer and driver
/// apps never call [register], so they never show it. A business SDK calls
/// [register] at bootstrap (`di_hooks`); a second call is a no-op (first
/// wins), and an SDK with its own look registers its own [sectionId] first.
class ConnectorsSection {
  ConnectorsSection._();

  static const String sectionId = 'base.connectors';

  /// Just above the footer ([BaseProfileFooter.sectionOrder] = 1000).
  static const int sectionOrder = 990;

  /// Adds the card to this app's profile. Call from a business SDK's bootstrap.
  static void register() => ProfileSectionRegistry.I.register(section());

  static ProfileSection section() => ProfileSection(
        id: sectionId,
        order: sectionOrder,
        requires: const {ProfileFacade.account},
        builder: (context) => ProfileSectionCard(
          child: ProfileNavTile(
            key: const ValueKey('base.connectors.open'),
            icon: Remix.plug_line,
            title: AppHelpers.getTranslation(TrKeys.connectors),
            subtitle: AppHelpers.getTranslation(TrKeys.connectorsCardSub),
            onTap: () {
              if (ProfileSectionNavigator.open(context, sectionId)) return;
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConnectorsPage()));
            },
          ),
        ),
        detailBuilder: (_) => const ConnectorsPage(embedded: true),
      );
}
