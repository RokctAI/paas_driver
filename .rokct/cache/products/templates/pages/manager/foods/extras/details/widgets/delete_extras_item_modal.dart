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
import 'package:products_sdk/src/common/infrastructure/models/data/seller_extras.dart';
import 'package:products_sdk/src/manager/application/extras/details/delete_item/delete_extras_item_provider.dart';
import 'package:products_sdk/src/manager/application/extras/details/extras_group_details_provider.dart';

class DeleteExtrasItemModal extends StatelessWidget {
  final SellerExtras extras;

  const DeleteExtrasItemModal({super.key, required this.extras});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final bool loading = ref.watch(deleteExtrasItemProvider).isLoading;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSheetHead(
              icon: Remix.delete_bin_line,
              tag: AppHelpers.getTranslation(TrKeys.delete),
              title:
                  '${AppHelpers.getTranslation(TrKeys.areYouSureToDelete)} ${extras.value}?',
              color: AppSheetLook.of(context).alert,
            ),
            AppSheetButton(
              AppHelpers.getTranslation(TrKeys.yes),
              kind: AppSheetButtonKind.danger,
              onTap: loading
                  ? null
                  : () => ref
                          .read(deleteExtrasItemProvider.notifier)
                          .deleteExtrasItem(
                        extrasId: extras.id,
                        success: () {
                          ref
                              .read(extrasGroupDetailsProvider.notifier)
                              .fetchGroupExtras(groupId: extras.extraGroupId);
                          context.maybePop();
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
