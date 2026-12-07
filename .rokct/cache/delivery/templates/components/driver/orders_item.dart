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

import 'package:auto_size_text/auto_size_text.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:delivery_sdk/src/driver/infrastructure/models/data/order_detail.dart';
import 'package:delivery_sdk/src/driver/presentation/widgets/driver_sheet_surface.dart';

import 'package:base_sdk/src/presentation/components/helper/shimmer.dart';
import 'package:base_sdk/src/presentation/components/loading/skeleton.dart';
import 'package:base_sdk/src/presentation/theme/app_style.dart';
import 'package:intl/intl.dart' as intl;

import 'order_detail.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/tr_keys.dart';

class OrdersItem extends StatelessWidget {
  final OrderDetailData order;
  final bool isOrder;
  final bool isActiveButton;

  /// Tablet plane widths: when set, a tap opens the order in the page's
  /// detail plane instead of the phone sheet.
  final ValueChanged<OrderDetailData>? onOpen;

  /// Lit while this order shows in the detail plane.
  final bool selected;

  const OrdersItem({
    super.key,
    required this.order,
    required this.isOrder,
    this.isActiveButton = false,
    this.onOpen,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        if (onOpen != null) {
          onOpen!(order);
          return;
        }
        DriverSheet.show(
          context,
          paddingTop: MediaQuery.paddingOf(context).top,
          radius: 12,
          modal: OrderDetail(
            isOrder: isOrder,
            order: order,
            isActiveButton: isActiveButton,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(vertical: 16.h),
        decoration: BoxDecoration(
          color: AppStyle.cardDark,
          borderRadius: BorderRadius.circular(10.r),
          border: selected
              ? Border.all(color: AppStyle.primary, width: 1.5)
              : null,
        ),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 32.r,
                        width: 32.r,
                        decoration: const BoxDecoration(
                          color: AppStyle.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: "${order.shop?.logoImg}",
                            fit: BoxFit.cover,
                            progressIndicatorBuilder: (context, url, progress) {
                              return ImageShimmer(isCircle: true, size: 32.r);
                            },
                            errorWidget: (context, url, error) {
                              return Container(
                                height: 32.r,
                                width: 32.r,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppStyle.bgGrey,
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Remix.image_line,
                                  color: AppStyle.black,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      16.horizontalSpace,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.shop?.translation?.title ?? "",
                            style: AppStyle.interSemi(
                              size: 14.sp,
                              letterSpacing: -0.3,
                            ),
                          ),
                          2.verticalSpace,
                          IntrinsicHeight(
                            child: Row(
                              children: [
                                Text(
                                  '№ ${order.id}',
                                  style: AppStyle.interNormal(
                                    size: 14.sp,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                const VerticalDivider(),
                                Text(
                                  intl.DateFormat("MMM dd hh:mm").format(
                                    DateTime.parse(
                                      order.createdAt ??
                                          DateTime.now().toString(),
                                    ),
                                  ),
                                  style: AppStyle.interNormal(
                                    size: 14.sp,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        width: 36.r,
                        height: 36.r,
                        decoration: BoxDecoration(
                          // Was the PINNED AppStyle.bgGrey. The Icon in it
                          // carries no colour at all, so it takes the theme's
                          // - white in dark mode - and vanished into the
                          // light chip. Both halves resolve now.
                          color: AppStyle.cardDarkAlt,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(Remix.bank_card_2_line),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.only(left: 14.w),
                    child: Column(
                      children: [
                        Container(
                          width: 4.r,
                          height: 4.r,
                          margin: EdgeInsets.only(bottom: 6.h, top: 2.h),
                          decoration: const BoxDecoration(
                            color: AppStyle.tabBarBorderColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Container(
                          width: 4.r,
                          height: 4.r,
                          margin: EdgeInsets.only(bottom: 6.h),
                          decoration: const BoxDecoration(
                            color: AppStyle.tabBarBorderColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 32.r,
                        width: 32.r,
                        decoration: const BoxDecoration(
                          color: AppStyle.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: order.user?.img ?? "",
                            fit: BoxFit.cover,
                            progressIndicatorBuilder: (context, url, progress) {
                              return ImageShimmer(isCircle: true, size: 32.r);
                            },
                            errorWidget: (context, url, error) {
                              return Container(
                                height: 32.r,
                                width: 32.r,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppStyle.bgGrey,
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Remix.image_line,
                                  color: AppStyle.black,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      16.horizontalSpace,
                      // Expanded: the column takes the width the ROW has,
                      // never the screen's. Guided Tour run 34166841914,
                      // tablet (1066 dp, three planes): the card sits in
                      // the profile host's 346 dp detail plane (order
                      // history, 1.21.3), but the address and customer
                      // lines were sized to the SCREEN width
                      // (MediaQuery.sizeOf(context).width - 124.w) and
                      // this row overflowed by 676 px. The cap below keeps
                      // the phone width exactly as it was; on planes the
                      // row bounds it.
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width - 124.w,
                              ),
                              child: Text(
                                order.address?.address ?? "",
                                style: AppStyle.interSemi(
                                  size: 14.sp,
                                  letterSpacing: -0.3,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.visible,
                              ),
                            ),
                            2.verticalSpace,
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.sizeOf(context).width - 124.w,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: AutoSizeText(
                                      order.user == null
                                          ? AppHelpers.getTranslation(
                                              TrKeys.deletedUser,
                                            )
                                          : order.user?.firstname ?? "",
                                      style: AppStyle.interNormal(
                                        size: 14.sp,
                                        letterSpacing: -0.3,
                                      ),
                                      maxLines: 1,
                                      minFontSize: 14,
                                    ),
                                  ),
                                  SizedBox(
                                    height: 12.r,
                                    child: const VerticalDivider(
                                      width: 8,
                                      thickness: 1,
                                    ),
                                  ),
                                  Expanded(
                                    child: AutoSizeText(
                                      order.user?.phone ?? "",
                                      style: AppStyle.interNormal(
                                        size: 14.sp,
                                        letterSpacing: -0.3,
                                      ),
                                      maxLines: 1,
                                      minFontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            16.verticalSpace,
            Divider(color: AppStyle.shimmerBase),
            8.verticalSpace,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Row(
                children: [
                  SvgPicture.asset("assets/svg/cutter.svg", width: 18.r),
                  10.horizontalSpace,
                  Expanded(
                    child: AutoSizeText(
                      AppHelpers.numberFormat(number: order.totalPrice ?? 0),
                      style: AppStyle.interSemi(size: 14.sp),
                      maxLines: 1,
                    ),
                  ),
                  Icon(Remix.takeaway_fill, size: 18.sp),
                  10.horizontalSpace,
                  Expanded(
                    child: AutoSizeText(
                      AppHelpers.numberFormat(number: order.deliveryFee ?? 0),
                      style: AppStyle.interSemi(size: 14.sp),
                      maxLines: 1,
                    ),
                  ),
                  Container(
                    width: 36.r,
                    height: 36.r,
                    decoration: BoxDecoration(
                      color: AppStyle.cardDarkAlt,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Remix.arrow_right_s_line),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// An [OrdersItem] while the list loads, block for block (Ray, 2026-11-29):
/// the still card, and inside it the shop picture, shop name and number/date
/// line, the card-type square, the two route dots, the customer picture with
/// address and name/phone lines, the divider, and the price row with its
/// two figures and the open square.
class OrdersItemSkeleton extends StatelessWidget {
  final int index;

  const OrdersItemSkeleton({super.key, this.index = 0});

  @override
  Widget build(BuildContext context) {
    Widget person(double top, double bottom) => Row(children: [
          SkeletonBox.circle(size: 32.r),
          16.horizontalSpace,
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SkeletonText(width: top, fontSize: 14.sp),
            2.verticalSpace,
            SkeletonText(width: bottom, fontSize: 14.sp),
          ]),
        ]);
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.symmetric(vertical: 16.h),
      decoration: BoxDecoration(
        color: AppStyle.cardFor(Theme.of(context).brightness),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Skeleton(
        child: Column(children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: person(skeletonWidth(index, 100, 40), 150),
                  ),
                  SkeletonBox(width: 36.r, height: 36.r, radius: 8),
                ]),
                Padding(
                  padding: EdgeInsets.only(left: 14.w, top: 4, bottom: 4),
                  child: Column(children: [
                    SkeletonBox.circle(size: 4.r),
                    4.verticalSpace,
                    SkeletonBox.circle(size: 4.r),
                  ]),
                ),
                person(skeletonWidth(index + 1, 170, 40), 160),
              ],
            ),
          ),
          16.verticalSpace,
          const SkeletonBox(height: 1, radius: 0),
          8.verticalSpace,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Row(children: [
              SkeletonBox(width: 18.r, height: 18.r, radius: 4),
              10.horizontalSpace,
              SkeletonText(width: 60, fontSize: 14.sp),
              const Spacer(),
              SkeletonBox(width: 18.r, height: 18.r, radius: 4),
              10.horizontalSpace,
              SkeletonText(width: 50, fontSize: 14.sp),
              const Spacer(),
              SkeletonBox(width: 36.r, height: 36.r, radius: 8),
            ]),
          ),
        ]),
      ),
    );
  }
}
