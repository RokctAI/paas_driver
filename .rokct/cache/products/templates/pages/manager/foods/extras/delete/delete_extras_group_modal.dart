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
import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import 'package:base_sdk/src/presentation/components/app_sheet.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:products_sdk/src/common/infrastructure/models/data/seller_extras_group.dart';
import 'package:products_sdk/src/manager/application/extras/delete/delete_extras_group_provider.dart';
import 'package:products_sdk/src/manager/application/extras/extras_provider.dart';

class DeleteExtrasGroupModal extends StatelessWidget {
  final SellerExtrasGroup group;

  const DeleteExtrasGroupModal({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final bool loading = ref.watch(deleteExtrasGroupProvider).isLoading;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSheetHead(
              icon: Remix.delete_bin_line,
              tag: AppHelpers.getTranslation(TrKeys.delete),
              title:
                  '${AppHelpers.getTranslation(TrKeys.areYouSureToDelete)} "${group.translation?.title}"?',
              color: AppSheetLook.of(context).alert,
            ),
            AppSheetButton(
              AppHelpers.getTranslation(TrKeys.yes),
              kind: AppSheetButtonKind.danger,
              onTap: loading
                  ? null
                  : () => ref
                          .read(deleteExtrasGroupProvider.notifier)
                          .deleteExtrasGroup(
                        groupId: group.id,
                        success: () {
                          ref.read(extrasProvider.notifier).fetchGroups();
                          context.router.popUntilRoot();
                        },
                      ),
            ),
            const SizedBox(height: 10),
            AppSheetButton(
              AppHelpers.getTranslation(TrKeys.cancel),
              kind: AppSheetButtonKind.outline,
              onTap: context.maybePop,
            ),
          ],
        );
      },
    );
  }
}
