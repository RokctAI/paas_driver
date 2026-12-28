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

import 'package:base_sdk/src/presentation/components/loading/skeleton.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:base_sdk/src/presentation/adaptive/planes.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'widgets/user_item.dart';
import 'widgets/create_user_modal.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:base_sdk/src/presentation/components/app_bars/custom_app_bar.dart';
import 'package:base_sdk/src/constants/app_constants.dart';
import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'package:base_sdk/src/presentation/components/buttons/pop_button.dart';
import 'package:base_sdk/src/presentation/components/keyboard_dismisser.dart';
import 'package:base_sdk/src/presentation/components/text_fields/search_text_field.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:orders_sdk/src/manager/application/order/shipping/user/order_user_provider.dart';
import 'package:base_sdk/src/presentation/components/app_sheet.dart';


// planes: single one picker step of the new-order flow; its lists use 2-3 columns on tablets
@RoutePage(name: 'ManagerSelectUserRoute')
class SelectUserPage extends ConsumerStatefulWidget {
  const SelectUserPage({super.key});

  @override
  ConsumerState<SelectUserPage> createState() => _SelectUserPageState();
}

class _SelectUserPageState extends ConsumerState<SelectUserPage> {
  late RefreshController _refreshController;

  @override
  void initState() {
    super.initState();
    _refreshController = RefreshController();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref
          .read(orderUserProvider.notifier)
          .initialFetchUsers(refreshController: _refreshController),
    );
  }

  @override
  void dispose() {
    super.dispose();
    _refreshController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardDismisser(
      child: Scaffold(
        backgroundColor: AppStyle.surfaceFor(Theme.of(context).brightness),
        body: Consumer(
          builder: (context, ref, child) {
            final state = ref.watch(orderUserProvider);
            final event = ref.read(orderUserProvider.notifier);
            return Column(
              children: [
                CustomAppBar(
                  bottomPadding: 4.h,
                  child: SearchTextField(
                    onChanged: (value) => event.setQuery(
                      refreshController: _refreshController,
                      text: value,
                    ),
                  ),
                ),
                state.isLoading
                    // Customer rows as they will look: picture, name, phone.
                    ? Expanded(
                        child: ListView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          padding: REdgeInsets.fromLTRB(16, 20, 16, 80),
                          itemCount: 7,
                          itemBuilder: (context, i) => Container(
                            height: 74.r,
                            margin: REdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: AppStyle.cardFor(
                                  Theme.of(context).brightness),
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Skeleton(
                              child: SkeletonListTile(
                                leadingSize: 50.r,
                                titleWidth: skeletonWidth(i, 110, 50),
                                subtitleWidth: 96,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Expanded(
                        child: SmartRefresher(
                          controller: _refreshController,
                          enablePullUp: true,
                          onRefresh: () => event.refreshUsers(
                            refreshController: _refreshController,
                          ),
                          onLoading: () => event.fetchMoreUsers(
                            refreshController: _refreshController,
                          ),
                          child: LayoutBuilder(builder: (context, box) {
                            // Phones: one column. Tablets: full-width rows in
                            // 2-3 columns.
                            final cols = PlaneHost.planeCountFor(box.maxWidth);
                            Widget item(int index) => UserItem(
                                  user: state.users[index],
                                  isSelected: index == state.selectedIndex,
                                  onTap: () {
                                    event.setSelectedUser(index);
                                    context.maybePop(state.users[index].phone);
                                  },
                                );
                            return ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              itemCount:
                                  (state.users.length + cols - 1) ~/ cols,
                              shrinkWrap: true,
                              padding: REdgeInsets.only(
                                left: 16,
                                right: 16,
                                top: 20,
                                bottom: 80,
                              ),
                              itemBuilder: (context, row) => cols == 1
                                  ? item(row)
                                  : Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        for (var c = 0; c < cols; c++) ...[
                                          if (c > 0) 12.horizontalSpace,
                                          Expanded(
                                            child: row * cols + c <
                                                    state.users.length
                                                ? item(row * cols + c)
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      ],
                                    ),
                            );
                          }),
                        ),
                      ),
              ],
            );
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: Padding(
          padding: REdgeInsets.all(16),
          child: Row(
            children: [
              const PopButton(heroTag: AppConstants.heroTagAddOrderButton),
              8.horizontalSpace,
              Expanded(
                child: CustomButton(
                  title: AppHelpers.getTranslation(TrKeys.addUser),
                  onPressed: () => showAppSheet(context, (_) => const CreateUserModal(), scroll: false, look: AppSheetLook.fromAppStyle(Brightness.light)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
