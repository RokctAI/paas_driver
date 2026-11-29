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

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:orders_sdk/src/common/presentation/components/plane_columns_list.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:base_sdk/src/application/parcels_list/parcel_list_notifier.dart';
import 'package:base_sdk/src/application/parcels_list/parcel_list_provider.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:base_sdk/src/presentation/components/app_bars/common_app_bar.dart';
import 'package:base_sdk/src/presentation/components/buttons/pop_button.dart';
import 'package:base_sdk/src/presentation/components/custom_tab_bar.dart';
import 'package:base_sdk/src/presentation/components/loading.dart';
import 'package:base_sdk/src/presentation/theme/theme.dart';

import 'package:orders_sdk/src/common/presentation/pages/parcel/parcel_item.dart';
import 'package:base_sdk/src/presentation/components/badges/empty_badge.dart';

@RoutePage()
class ParcelListPage extends ConsumerStatefulWidget {
  const ParcelListPage({super.key});

  @override
  ConsumerState<ParcelListPage> createState() => _ParcelListPageState();
}

class _ParcelListPageState extends ConsumerState<ParcelListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late RefreshController activeRefreshController;
  late RefreshController historyRefreshController;
  late ParcelListNotifier event;

  final _tabs = [
    Tab(text: AppHelpers.getTranslation(TrKeys.activeParcel)),
    Tab(text: AppHelpers.getTranslation(TrKeys.parcelHistory)),
  ];

  @override
  void initState() {
    activeRefreshController = RefreshController();
    historyRefreshController = RefreshController();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(parcelListProvider.notifier).fetchActiveOrders(context);
      ref.read(parcelListProvider.notifier).fetchHistoryOrders(context);
    });
    super.initState();
  }

  @override
  void didChangeDependencies() {
    event = ref.read(parcelListProvider.notifier);
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _tabController.dispose();
    activeRefreshController.dispose();
    historyRefreshController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final bool isLtr = LocalStorage.getLangLtr();
    final state = ref.watch(parcelListProvider);
    return Directionality(
      textDirection: isLtr ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDarkMode ? AppStyle.mainBackDark : AppStyle.bgGrey,
        body: Column(
          children: [
            CommonAppBar(
              child: Text(
                AppHelpers.getTranslation(TrKeys.parcels),
                style: AppStyle.interNoSemi(
                  size: 18,
                  color: AppStyle.inkFor(Theme.of(context).brightness),
                ),
              ),
            ),
            16.verticalSpace,
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Column(
                  children: [
                    CustomTabBar(
                      isScrollable: false,
                      tabController: _tabController,
                      tabs: _tabs,
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          state.isActiveLoading
                              ? const Loading()
                              : SmartRefresher(
                                  controller: activeRefreshController,
                                  enablePullDown: true,
                                  enablePullUp: true,
                                  onRefresh: () {
                                    event.fetchActiveOrdersPage(
                                      context,
                                      activeRefreshController,
                                      isRefresh: true,
                                    );
                                    activeRefreshController.refreshCompleted();
                                  },
                                  onLoading: () {
                                    event.fetchActiveOrdersPage(
                                      context,
                                      activeRefreshController,
                                    );
                                  },
                                  child: state.activeOrders.isNotEmpty
                                      ? PlaneColumnsList(
                                          shrinkWrap: true,
                                          padding: EdgeInsets.only(top: 24.h),
                                          itemCount: state.activeOrders.length,
                                          itemBuilder: (context, index) {
                                            return ParcelItem(
                                              parcel: state.activeOrders[index],
                                              isActive: true,
                                            );
                                          },
                                        )
                                      : _resultEmpty(),
                                ),
                          state.isHistoryLoading
                              ? const Loading()
                              : SmartRefresher(
                                  controller: historyRefreshController,
                                  enablePullDown: true,
                                  enablePullUp: true,
                                  onRefresh: () {
                                    event.fetchHistoryOrdersPage(
                                      context,
                                      historyRefreshController,
                                      isRefresh: true,
                                    );
                                    historyRefreshController.refreshCompleted();
                                  },
                                  onLoading: () {
                                    event.fetchHistoryOrdersPage(
                                      context,
                                      historyRefreshController,
                                    );
                                  },
                                  child: PlaneColumnsList(
                                    padding: EdgeInsets.only(top: 24.h),
                                    itemCount: state.historyOrders.length,
                                    itemBuilder: (context, index) {
                                      return ParcelItem(
                                        parcel: state.historyOrders[index],
                                        isActive: false,
                                      );
                                    },
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
        floatingActionButton: Padding(
          padding: EdgeInsets.only(left: 16.w),
          child: const PopButton(),
        ),
      ),
    );
  }
}

Widget _resultEmpty() {
  return EmptyBadge(
    subtitleText: "Your Parcel Orders will appear here",
    titleText: "No Parcel Orders",
  );
}
