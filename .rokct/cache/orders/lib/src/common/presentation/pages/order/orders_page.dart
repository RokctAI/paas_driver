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
import 'package:base_sdk/src/application/orders_list/orders_list_notifier.dart';
import 'package:base_sdk/src/application/orders_list/orders_list_provider.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:base_sdk/src/presentation/components/app_bars/common_app_bar.dart';
import 'package:base_sdk/src/presentation/components/buttons/pop_button.dart';
import 'package:base_sdk/src/presentation/components/custom_tab_bar.dart';
import 'package:base_sdk/src/presentation/components/loading.dart';
import 'package:base_sdk/src/presentation/theme/theme.dart';
import 'package:orders_sdk/src/common/presentation/pages/order/widgets/orders_item.dart';
import 'package:base_sdk/src/presentation/components/badges.dart';
import 'package:base_sdk/src/guide/guide_anchor.dart';
import 'package:base_sdk/src/guide/guide_definition.dart';
import 'package:base_sdk/src/guide/guide_host.dart';

const GuideDefinition ordersListGuide = GuideDefinition(id: 'orders.list', steps: [GuideStep(id: 'orders.list.tabs', anchor: 'orders.list.tabs', title: 'Filter by status', body: 'Use these tabs to see orders by status.')]);

@RoutePage()
class OrdersListPage extends ConsumerStatefulWidget {
  const OrdersListPage({super.key});

  @override
  ConsumerState<OrdersListPage> createState() => _OrderPageState();
}

class _OrderPageState extends ConsumerState<OrdersListPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late RefreshController activeRefreshController;
  late RefreshController historyRefreshController;
  late RefreshController refundRefreshController;
  late OrdersListNotifier event;

  final _tabs = [
    Tab(text: AppHelpers.getTranslation(TrKeys.activeOrders)),
    Tab(text: AppHelpers.getTranslation(TrKeys.orderHistory)),
    Tab(text: AppHelpers.getTranslation(TrKeys.reFound)),
  ];

  @override
  void initState() {
    activeRefreshController = RefreshController();
    historyRefreshController = RefreshController();
    refundRefreshController = RefreshController();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ordersListProvider.notifier).fetchActiveOrders(context);
      ref.read(ordersListProvider.notifier).fetchHistoryOrders(context);
      ref.read(ordersListProvider.notifier).fetchRefundOrders(context);
    });
    super.initState();
  }

  @override
  void didChangeDependencies() {
    event = ref.read(ordersListProvider.notifier);
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _tabController.dispose();
    activeRefreshController.dispose();
    historyRefreshController.dispose();
    refundRefreshController.dispose();
    super.dispose();
  }

  /// The page sits under its own GuideHost, so its coach-mark shows here only
  /// and never in the app's MaterialApp builder.
  @override
  Widget build(BuildContext context) => GuideHost(definition: ordersListGuide, child: _buildPage(context));

  Widget _buildPage(BuildContext context) {
    final bool isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final bool isLtr = LocalStorage.getLangLtr();
    final state = ref.watch(ordersListProvider);
    return Directionality(
      textDirection: isLtr ? TextDirection.ltr : TextDirection.rtl,
      child: Scaffold(
        backgroundColor: isDarkMode ? AppStyle.mainBackDark : AppStyle.bgGrey,
        body: Column(
          children: [
            CommonAppBar(
              child: Text(
                AppHelpers.getTranslation(TrKeys.order),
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
                    GuideAnchor(
                      id: 'orders.list.tabs',
                      child: CustomTabBar(
                        isScrollable: true,
                        tabController: _tabController,
                        tabs: _tabs,
                      ),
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
                                            return OrdersItem(
                                              order: state.activeOrders[index],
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
                                      return OrdersItem(
                                        order: state.historyOrders[index],
                                        isActive: false,
                                      );
                                    },
                                  ),
                                ),
                          state.isRefundLoading
                              ? const Loading()
                              : SmartRefresher(
                                  controller: refundRefreshController,
                                  enablePullDown: true,
                                  enablePullUp: true,
                                  onRefresh: () {
                                    event.fetchRefundOrdersPage(
                                      context,
                                      refundRefreshController,
                                      isRefresh: true,
                                    );
                                    refundRefreshController.refreshCompleted();
                                  },
                                  onLoading: () {
                                    event.fetchRefundOrdersPage(
                                      context,
                                      refundRefreshController,
                                    );
                                  },
                                  child: PlaneColumnsList(
                                    padding: EdgeInsets.only(top: 24.h),
                                    itemCount: state.refundOrders.length,
                                    itemBuilder: (context, index) {
                                      return OrdersItem(
                                        isRefund: true,
                                        isActive: false,
                                        refund: state.refundOrders[index],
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
    subtitleText: "Your Orders will appear here",
    titleText: "No Orders",
  );
}
