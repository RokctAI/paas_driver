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
import 'package:base_sdk/src/domain/interface/shops.dart';
import 'package:base_sdk/src/models/data/address_old_data.dart';
import 'package:base_sdk/src/models/models.dart';
import 'package:base_sdk/src/handlers/handlers.dart';
import 'package:base_sdk/src/handlers/platform_gateway.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:base_sdk/src/models/data/filter_model.dart';

class ShopsRepository implements ShopsRepositoryFacade {
  /// Universal platform gateway (fleet rule 2026-08-15): cmds mirror the
  /// owning modules' `manifest.json` whitelisted-method keys with the app
  /// segment dropped (`api.shop.*`, plus cross-module `api.cart.join_order`,
  /// `api.delivery.check_delivery_zone`, `api.story.get_story`,
  /// `api.tag.get_tags`, `api.product.get_suggest_price`).
  static const _gateway = PlatformGateway();

  @override
  Future<ApiResult<ShopsPaginateResponse>> searchShops({
    required String text,
    String? categoryId,
  }) async {
    final params = {
      'search': text,
      if (categoryId != null) 'category_id': categoryId,
    };
    try {
      final response = await _gateway.call(
        'api.shop.search_shops',
        payload: params,
        requireAuth: false,
      );
      return ApiResult.success(
        data: ShopsPaginateResponse.fromJson(response),
      );
    } catch (e) {
      debugPrint('==> search shops failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<ShopsPaginateResponse>> getAllShops(
    int page, {
    String? categoryId,
    FilterModel? filterModel,
    bool? isOpen,
    bool? verify,
  }) async {
    final params = {
      'limit_start': (page - 1) * 10,
      'limit_page_length': 10,
      if (categoryId != null) 'category_id': categoryId,
      if (filterModel?.sort != null) 'order_by': filterModel!.sort,
      if (isOpen ?? false) 'open': 1,
      if (verify ?? false) 'verify': 1,
    };
    try {
      final response = await _gateway.call(
        'api.shop.get_shops',
        payload: params,
        requireAuth: false,
      );
      return ApiResult.success(
        data: ShopsPaginateResponse.fromJson(response),
      );
    } catch (e) {
      debugPrint('==> get all shops failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<SingleShopResponse>> getSingleShop({
    required String uuid,
  }) async {
    try {
      // merchants' shop.get_shop_details(uuid) (fixplan M22).
      final response = await _gateway.call(
        'api.shop.get_shop_details',
        payload: {'uuid': uuid},
        requireAuth: false,
      );
      return ApiResult.success(
        data: SingleShopResponse.fromJson(response),
      );
    } catch (e) {
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<bool>> checkDriverZone(
    LatLng location, {
    String? shopId,
  }) async {
    try {
      final data = {
        'latitude': location.latitude,
        'longitude': location.longitude,
        if (shopId != null) 'shop_id': shopId,
      };
      // zones delivery module owns check_delivery_zone.
      final response = await _gateway.call(
        'api.delivery.check_delivery_zone',
        payload: data,
        requireAuth: false,
      );
      return ApiResult.success(data: response["status"] == "success");
    } catch (e) {
      debugPrint('==> get delivery zone failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  // NOTE: `joinOrder` reaches a server-side placeholder. Everything
  // else below is served by the gateway cmds named at each call.

  @override
  Future<ApiResult<ShopsPaginateResponse>> getNearbyShops(
    double latitude,
    double longitude,
  ) async {
    final params = {'latitude': latitude, 'longitude': longitude};
    try {
      final response = await _gateway.call(
        'api.shop.get_nearby_shops',
        payload: params,
        requireAuth: false,
      );
      return ApiResult.success(
        data: ShopsPaginateResponse.fromJson(response),
      );
    } catch (e) {
      debugPrint('==> get nearby shops failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<BranchResponse>> getShopBranch({
    required String uuid,
  }) async {
    try {
      // merchants' shop.get_shop_branches(shop_id), guest-allowed (fixplan
      // M23); accepts the shop uuid or docname.
      final response = await _gateway.call(
        'api.shop.get_shop_branches',
        payload: {'shop_id': uuid},
        requireAuth: false,
      );
      return ApiResult.success(data: BranchResponse.fromJson(response));
    } catch (e) {
      debugPrint('==> get shop branch failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult> joinOrder({
    required String shopId,
    required String name,
    required String cartId,
  }) async {
    try {
      // Group-order join lives in orders' cart module (cart.join_order);
      // its kwargs are cart_id/user_name — there is no shop_id kwarg, and
      // the server side is still a placeholder (fixplan M2).
      await _gateway.tenant(
        'api.cart.join_order',
        {'cart_id': cartId, 'user_name': name},
      );
      return const ApiResult.success(data: null);
    } catch (e) {
      debugPrint('==> join order failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<ShopsPaginateResponse>> getShopFilter({
    String? categoryId,
    required int page,
    String? subCategoryId,
  }) async {
    return getAllShops(page, categoryId: categoryId);
  }

  @override
  Future<ApiResult<ShopsPaginateResponse>> getPickupShops() async {
    try {
      // merchants' shop.get_shops(**kwargs) maps takeaway=1 onto the
      // pickup filter (fixplan M24).
      final response = await _gateway.call(
        'api.shop.get_shops',
        payload: {'takeaway': 1},
        requireAuth: false,
      );
      return ApiResult.success(
        data: ShopsPaginateResponse.fromJson(response),
      );
    } catch (e) {
      debugPrint('==> get pickup shops failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<ShopsPaginateResponse>> getShopsByIds(
    List<String> shopIds,
  ) async {
    try {
      // Backend kwarg is shop_ids (shop.get_shops_by_ids); the old 'ids'
      // key was never read server-side.
      final response = await _gateway.call(
        'api.shop.get_shops_by_ids',
        payload: {'shop_ids': shopIds},
        requireAuth: false,
      );
      return ApiResult.success(
        data: ShopsPaginateResponse.fromJson(response),
      );
    } catch (e) {
      debugPrint('==> get shops by ids failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  /// A delivery time as the server keeps it, a text: "30", not "30.0".
  static String _wholeOrDecimal(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  @override
  Future<ApiResult<void>> createShop({
    required double tax,
    required List<String> documents,
    required double deliveryTo,
    required double deliveryFrom,
    required String deliveryType,
    required String phone,
    required String name,
    required String category,
    required String description,
    required double startPrice,
    required double perKm,
    AddressNewModel? address,
    String? logoImage,
    String? backgroundImage,
  }) async {
    // The server's own words for a Shop (merchants doctype_specs.json): it
    // refuses a shop without `shop_name` and reads nothing from other names.
    final place = address?.location ?? const [];
    final street = address?.address?.address ?? address?.title ?? '';
    final data = {
      'shop_name': name,
      'phone': phone,
      'description': description,
      'tax': tax,
      'price': startPrice,
      'price_per_km': perKm,
      'delivery_time_type': deliveryType,
      'delivery_time_from': _wholeOrDecimal(deliveryFrom),
      'delivery_time_to': _wholeOrDecimal(deliveryTo),
      'documents': documents,
      if (category.isNotEmpty) 'category': category,
      if (street.isNotEmpty) 'address': street,
      if (place.length >= 2)
        'location': {'latitude': place[0], 'longitude': place[1]},
      if (logoImage != null) 'logo': logoImage,
      if (backgroundImage != null) 'cover_photo': backgroundImage,
    };
    try {
      // Backend signature is create_shop(shop_data) — the fields ride inside
      // a single shop_data map.
      await _gateway.tenant('api.shop.create_shop', {'shop_data': data});
      return const ApiResult.success(data: null);
    } catch (e) {
      debugPrint('==> create shop failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<ShopsPaginateResponse>> getShopsRecommend(int page) async {
    // The base_sdk facade fixes this signature to `(int page)`, but
    // merchants' shop.get_shops_recommend(latitude, longitude, lang) has no
    // paging and REQUIRES coordinates: they come from the selected address,
    // falling back to the tenant's initial location (fixplan M1). `page` is
    // not sent — the server would only drop it.
    final payload = recommendPayload(
      selected: LocalStorage.getAddressSelected(),
      fallbackLatitude: AppHelpers.getInitialLatitude(),
      fallbackLongitude: AppHelpers.getInitialLongitude(),
    );
    try {
      final response = await _gateway.call(
        'api.shop.get_shops_recommend',
        payload: payload,
        requireAuth: false,
      );
      return ApiResult.success(
        data: ShopsPaginateResponse.fromJson(response),
      );
    } catch (e) {
      debugPrint('==> get recommended shops failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  /// The `get_shops_recommend` payload: the selected address's coordinates
  /// when it has them, else the tenant's initial location; a key is only
  /// present when a value exists, so the server's own defaults apply.
  @visibleForTesting
  static Map<String, dynamic> recommendPayload({
    AddressData? selected,
    double? fallbackLatitude,
    double? fallbackLongitude,
  }) {
    final double? latitude = selected?.location?.latitude ?? fallbackLatitude;
    final double? longitude =
        selected?.location?.longitude ?? fallbackLongitude;
    return {
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }

  @override
  Future<ApiResult<List<List<StoryModel?>?>?>> getStory(int page) async {
    try {
      final response = await _gateway.call(
        'api.story.get_story',
        payload: {'page': page},
        requireAuth: false,
      );
      return ApiResult.success(
        // story.get_story returns a bare list of story groups; the gateway
        // already stripped Frappe's envelope, so `message` is not re-read
        // (a still-wrapped map is tolerated, as in shop_loads_repository).
        data: storyModelFromJson(
          response is Map && response.containsKey('message')
              ? response['message']
              : response,
        ),
      );
    } catch (e) {
      debugPrint('==> get story failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<TagResponse>> getTags(String categoryId) async {
    try {
      // Tags live in products' tag module: tag.get_tags(lang) returns every
      // Tag row — the doctype has no category link to filter on, so
      // category_id is not sent and the UI sees all tags (fixplan M3,
      // recorded behaviour).
      final response = await _gateway.call(
        'api.tag.get_tags',
        requireAuth: false,
      );
      return ApiResult.success(data: TagResponse.fromJson(response));
    } catch (e) {
      debugPrint('==> get tags failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }

  @override
  Future<ApiResult<PriceModel>> getSuggestPrice() async {
    try {
      // Suggested price lives in products' product module
      // (product.get_suggest_price).
      final response = await _gateway.call(
        'api.product.get_suggest_price',
        requireAuth: false,
      );
      return ApiResult.success(
        // product.get_suggest_price returns the full {timestamp, status,
        // message, data} map itself; its `message` is a human string, so it
        // must not be unwrapped again after the gateway strip.
        data: PriceModel.fromJson(
          (response is Map && response['data'] is Map
                  ? response
                  : (response as Map)['message'] as Map)
              .cast<String, dynamic>(),
        ),
      );
    } catch (e) {
      debugPrint('==> get suggest price failure: $e');
      return ApiResult.failure(
        error: AppHelpers.errorHandler(e),
        statusCode: NetworkExceptions.getDioStatus(e),
      );
    }
  }
}
