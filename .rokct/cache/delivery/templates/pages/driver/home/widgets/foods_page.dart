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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:delivery_sdk/src/driver/application/order/order_provider.dart';
import 'package:delivery_sdk/src/driver/infrastructure/models/data/order_detail.dart';


import 'package:base_sdk/src/presentation/components/loading.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:${package}/presentation/component/product_item.dart';
import 'package:base_sdk/src/presentation/components/title_icon.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

class FoodsPage extends ConsumerStatefulWidget {
  final OrderDetailData order;

  const FoodsPage({super.key, required this.order});

  @override
  ConsumerState<FoodsPage> createState() => _FoodsPageState();
}

class _FoodsPageState extends ConsumerState<FoodsPage> {
  bool hasData = true;

  @override
  void initState() {
    if (widget.order.details?.isEmpty ?? true) {
      hasData = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref
            .read(orderProvider.notifier)
            .showOrder(context, widget.order.id ?? '');
      });
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(orderProvider);
    final brightness = Theme.of(context).brightness;
    return state.isLoading
        ? const Loading()
        : SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TitleAndIcon(
                  title: AppHelpers.getTranslation(TrKeys.foods),
                  titleColor: AppStyle.textPrimary,
                ),
                16.verticalSpace,
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.r),
                    color: AppStyle.cardFor(Theme.of(context).brightness),
                  ),
                  padding: EdgeInsets.all(16.r),
                  child: Column(
                    children: [
                      ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: hasData
                              ? (widget.order.details?.length ?? 0)
                              : (state.order?.details?.length ?? 0),
                          itemBuilder: (context, index) {
                            return Padding(
                              padding: EdgeInsets.symmetric(vertical: 6.h),
                              child: Column(
                                children: [
                                  ProductItem(
                                    product: hasData
                                        ? (widget.order.details?[index].stock
                                            ?.product)
                                        : (state.order?.details?[index].stock
                                            ?.product),
                                    amount: hasData
                                        ? (widget
                                            .order.details?[index].quantity)
                                        : (state
                                            .order?.details?[index].quantity),
                                    price: AppHelpers.numberFormat(
                                        number: hasData
                                            ? (widget.order.details?[index]
                                                .totalPrice)
                                            : state.order?.details?[index]
                                                .totalPrice),
                                  ),
                                  if (state.order?.details?[index].note !=
                                          null &&
                                      state.order?.details?[index].note != '')
                                    Text(
                                      "${AppHelpers.getTranslation(TrKeys.note)}: ${state.order?.details?[index].note}",
                                      style: AppStyle.interRegular(
                                          color: AppStyle.inkFor(Theme.of(context).brightness),
                                          size: 14.sp,
                                          letterSpacing: -0.3),
                                    ),
                                ],
                              ),
                            );
                          }),
                      _priceItem(
                        brightness: brightness,
                        title: TrKeys.subtotal,
                        price: hasData
                            ? widget.order.originPrice
                            : state.order?.originPrice,
                      ),
                      _priceItem(
                        brightness: brightness,
                        title: TrKeys.tax,
                        price: hasData ? widget.order.tax : state.order?.tax,
                      ),
                      _priceItem(
                        brightness: brightness,
                        title: TrKeys.serviceFee,
                        price: hasData
                            ? widget.order.serviceFee
                            : state.order?.serviceFee,
                      ),
                      _priceItem(
                        brightness: brightness,
                        title: TrKeys.deliveryFee,
                        price: hasData
                            ? widget.order.deliveryFee
                            : state.order?.deliveryFee,
                      ),
                      _priceItem(
                        brightness: brightness,
                        isDiscount: true,
                        title: TrKeys.discount,
                        price: hasData
                            ? widget.order.totalDiscount
                            : state.order?.totalDiscount,
                      ),
                      _priceItem(
                        brightness: brightness,
                        isDiscount: true,
                        title: TrKeys.coupon,
                        price: state.order?.couponPrice,
                      ),
                      _priceItem(
                        brightness: brightness,
                        isTotal: true,
                        title: TrKeys.total,
                        price: hasData
                            ? widget.order.totalPrice
                            : state.order?.totalPrice,
                      ),
                    ],
                  ),
                ),
                16.verticalSpace,
              ],
            ),
          );
  }

  _priceItem({
    required String title,
    required num? price,
    required Brightness brightness,
    bool isTotal = false,
    bool isDiscount = false,
  }) {
    return (price ?? 0) == 0
        ? const SizedBox.shrink()
        : Column(
            children: [
              2.verticalSpace,
              // Was AppStyle.black at 40% - a near-black rule that is
              // invisible on the dark card this table now sits on.
              Divider(color: AppStyle.strokeFor(brightness)),
              2.verticalSpace,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppHelpers.getTranslation(title),
                    style: isTotal
                        ? AppStyle.interSemi(size: 16.sp, letterSpacing: -0.3)
                        : AppStyle.interNormal(
                            size: 14.sp,
                            letterSpacing: -0.3,
                            color: isDiscount ? AppStyle.red : AppStyle.inkFor(brightness),
                          ),
                  ),
                  Text(
                    (isDiscount ? '-' : '') +
                        AppHelpers.numberFormat(number: price),
                    style: isTotal
                        ? AppStyle.interSemi(size: 16.sp, letterSpacing: -0.3)
                        : AppStyle.interNormal(
                            size: 14.sp,
                            letterSpacing: -0.3,
                            color: isDiscount ? AppStyle.red : AppStyle.inkFor(brightness),
                          ),
                  )
                ],
              ),
            ],
          );
  }
}
