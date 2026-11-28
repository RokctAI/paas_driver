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

// ignore_for_file: use_build_context_synchronously

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:${package}/presentation/pages/home/widgets/foods_page.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';

import 'package:delivery_sdk/src/driver/infrastructure/models/data/order_detail.dart';
import 'package:delivery_sdk/src/driver/presentation/widgets/driver_sheet_surface.dart';

import 'package:base_sdk/src/presentation/components/buttons/custom_button.dart';
import 'image_dialog.dart';
import 'order_item.dart';
import 'package:base_sdk/src/constants/app_constants.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/marker_image_cropper.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:delivery_sdk/src/driver/application/home/home_provider.dart';

class OrderDetail extends StatelessWidget {
  final OrderDetailData order;
  final bool isOrder;
  final bool isActiveButton;

  /// False when the order's items already show in a neighbouring plane
  /// (three-plane tablets), so the "Order information" button is hidden.
  final bool showInfoButton;

  const OrderDetail({
    super.key,
    this.isOrder = false,
    required this.order,
    this.isActiveButton = false,
    this.showInfoButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      shrinkWrap: true,
      children: [
        OrderItem(order: order, isSetCurrentOrder: isOrder && isActiveButton),
        isOrder
            ? Column(
                children: [
                  if (showInfoButton) ...[
                  16.verticalSpace,
                  CustomButton(
                    title: AppHelpers.getTranslation(TrKeys.orderInformation),
                    onPressed: () {
                      DriverSheet.show(
                        context,
                        surface: true,
                        modal: FoodsPage(order: order),
                      );
                    },
                    background: AppStyle.transparent,
                    // Both were the PINNED AppStyle.black (textColor by way
                    // of CustomButton's default). On a TRANSPARENT background
                    // over the dark sheet that is a near-black rule and label
                    // on a near-black ground - the button was invisible.
                    borderColor: AppStyle.textPrimary,
                    textColor: AppStyle.textPrimary,
                  ),
                  ],
                  16.verticalSpace,
                  Consumer(
                    builder: (context, ref, child) {
                      return CustomButton(
                        isLoading: ref.watch(homeProvider).isLoading,
                        title: AppHelpers.getTranslation(
                          isOrder
                              ? (order.status != "on_a_way"
                                    ? TrKeys.startShopping
                                    : TrKeys.completeCheckout)
                              : TrKeys.order,
                        ),
                        onPressed: () async {
                          if (order.deliveryman == null) {
                            final ImageCropperForMarker image =
                                ImageCropperForMarker();
                            ref
                                .read(homeProvider.notifier)
                                .goMarket(
                                  context: context,
                                  orderId: order.id,
                                  setOrder: !isActiveButton && true,
                                  order: order,
                                  onSuccess: () async {
                                    ref
                                        .read(homeProvider.notifier)
                                        .getRoutingAll(
                                          context: context,
                                          start: LatLng(
                                            LocalStorage.getAddressSelected()
                                                    ?.latitude ??
                                                AppConstants.demoLatitude,
                                            LocalStorage.getAddressSelected()
                                                    ?.longitude ??
                                                AppConstants.demoLongitude,
                                          ),
                                          end: LatLng(
                                            double.parse(
                                              order.shop?.location?.latitude ??
                                                  "0",
                                            ),
                                            double.parse(
                                              order.shop?.location?.longitude ??
                                                  "0",
                                            ),
                                          ),
                                          market: Marker(
                                            markerId: const MarkerId("Shop"),
                                            position: LatLng(
                                              double.parse(
                                                order
                                                        .shop
                                                        ?.location
                                                        ?.latitude ??
                                                    "41.285127",
                                              ),
                                              double.parse(
                                                order
                                                        .shop
                                                        ?.location
                                                        ?.longitude ??
                                                    "69.172530",
                                              ),
                                            ),
                                            icon: await image.resizeAndCircle(
                                              order.shop?.logoImg ?? "",
                                              120,
                                            ),
                                          ),
                                        );
                                    context.router.popUntilRoot();
                                  },
                                );
                          } else {
                            final ImageCropperForMarker image =
                                ImageCropperForMarker();
                            if (order.status != "on_a_way") {
                              ref
                                  .read(homeProvider.notifier)
                                  .getRoutingAll(
                                    context: context,
                                    start: LatLng(
                                      LocalStorage.getAddressSelected()
                                              ?.latitude ??
                                          AppConstants.demoLatitude,
                                      LocalStorage.getAddressSelected()
                                              ?.longitude ??
                                          AppConstants.demoLongitude,
                                    ),
                                    end: LatLng(
                                      double.parse(
                                        order.shop?.location?.latitude ??
                                            "41.285127",
                                      ),
                                      double.parse(
                                        order.shop?.location?.longitude ??
                                            "69.172530",
                                      ),
                                    ),
                                    market: Marker(
                                      markerId: const MarkerId("Shop"),
                                      position: LatLng(
                                        double.parse(
                                          order.shop?.location?.latitude ??
                                              "41.285127",
                                        ),
                                        double.parse(
                                          order.shop?.location?.longitude ??
                                              "69.172530",
                                        ),
                                      ),
                                      icon: await image.resizeAndCircle(
                                        order.shop?.logoImg ?? "",
                                        120,
                                      ),
                                    ),
                                  );
                            } else {
                              ref
                                  .read(homeProvider.notifier)
                                  .getRoutingAll(
                                    context: context,
                                    start: LatLng(
                                      LocalStorage.getAddressSelected()
                                              ?.latitude ??
                                          AppConstants.demoLatitude,
                                      LocalStorage.getAddressSelected()
                                              ?.longitude ??
                                          AppConstants.demoLongitude,
                                    ),
                                    end: LatLng(
                                      double.parse(
                                        order.location?.latitude ?? "41.285127",
                                      ),
                                      double.parse(
                                        order.location?.longitude ??
                                            "69.172530",
                                      ),
                                    ),
                                    market: Marker(
                                      markerId: const MarkerId("User"),
                                      position: LatLng(
                                        double.parse(
                                          order.location?.latitude ??
                                              "41.285127",
                                        ),
                                        double.parse(
                                          order.location?.longitude ??
                                              "69.172530",
                                        ),
                                      ),
                                      icon: await image.resizeAndCircle(
                                        order.user?.img ?? "",
                                        120,
                                      ),
                                    ),
                                  );
                            }
                            order.status != "on_a_way"
                                ? ref
                                      .read(homeProvider.notifier)
                                      .goMarket(
                                        context: context,
                                        orderId: "",
                                        order: order,
                                        setOrder: !isActiveButton,
                                        onSuccess: () {},
                                      )
                                : ref
                                      .read(homeProvider.notifier)
                                      .goClient(
                                        context,
                                        order.id,
                                        order: order,
                                      );
                            Navigator.pop(context);
                            Navigator.pop(context);
                          }
                        },
                      );
                    },
                  ),
                  16.verticalSpace,
                ],
              )
            : Column(
                children: [
                  16.verticalSpace,
                  if (order.afterDeliveredImage != null)
                    GestureDetector(
                      onTap: () {
                        AppHelpers.showAlertDialog(
                          context: context,
                          child: ImageDialog(img: order.afterDeliveredImage),
                        );
                      },
                      child: Container(
                        margin: EdgeInsets.only(top: 8.h),
                        decoration: BoxDecoration(
                          color: AppStyle.transparent,
                          border: Border.all(color: AppStyle.textPrimary),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        padding: REdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              AppHelpers.getTranslation(TrKeys.orderImage),
                              style: AppStyle.interNormal(
                                size: 14.sp,
                                color: AppStyle.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                            12.horizontalSpace,
                            const Icon(Remix.gallery_fill),
                          ],
                        ),
                      ),
                    ),
                  16.verticalSpace,
                ],
              ),
      ],
    );
  }
}
