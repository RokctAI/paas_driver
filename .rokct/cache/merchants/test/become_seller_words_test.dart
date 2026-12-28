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


// "Become a seller" (customer app) must send the server's own words for a
// Shop: `shop_name`, `price`, `price_per_km`, `delivery_time_*`, `cover_photo`
// and a flat `address`. The request is captured, not sent: no socket opens.
// The fake gateway below is copied from gateway_cmd_test.dart (small part).

// compliance-ignore-file: flutter-http-timeout (test or caller of base_sdk's shared HttpService (timeouts set there); no Dio client is built here without timeouts)

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:base_sdk/src/handlers/handlers.dart';
import 'package:base_sdk/src/handlers/http_service.dart';
import 'package:base_sdk/src/models/data/address_information.dart';
import 'package:base_sdk/src/models/data/address_new_data.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:merchants_sdk/src/common/infrastructure/repositories/shops_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A recording stand-in for base_sdk's [HttpService]: every request is
/// captured (gateway envelope `{cmd, payload}`) and answered with an empty
/// `{"message": {}}` body, unwrapped by the same interceptor production uses.
class FakeGatewayHttp extends HttpService {
  final List<RecordedCall> calls = [];

  RecordedCall get last => calls.last;

  @override
  Dio client({bool requireAuth = false, bool routing = false}) {
    final dio = Dio(BaseOptions(baseUrl: 'https://gateway.test'))
      ..httpClientAdapter = _RecordingAdapter(this, requireAuth)
      ..interceptors.add(const FrappeResponseInterceptor());
    return dio;
  }
}

class RecordedCall {
  final String path;
  final bool requireAuth;
  final Map<String, dynamic> body;

  RecordedCall(this.path, this.requireAuth, this.body);

  String? get cmd => body['cmd'] as String?;
  Map<String, dynamic>? get payload =>
      (body['payload'] as Map?)?.cast<String, dynamic>();
}

class _RecordingAdapter implements HttpClientAdapter {
  final FakeGatewayHttp owner;
  final bool requireAuth;

  _RecordingAdapter(this.owner, this.requireAuth);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final dynamic data = options.data;
    owner.calls.add(RecordedCall(
      options.path,
      requireAuth,
      data is Map ? data.cast<String, dynamic>() : <String, dynamic>{},
    ));
    return ResponseBody.fromString(
      jsonEncode({'message': <String, dynamic>{}}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Every key of every map inside [value], at any depth.
Set<String> _allKeys(dynamic value) {
  final out = <String>{};
  void walk(dynamic v) {
    if (v is Map) {
      for (final entry in v.entries) {
        out.add(entry.key.toString());
        walk(entry.value);
      }
    } else if (v is List) {
      for (final item in v) {
        walk(item);
      }
    }
  }

  walk(value);
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeGatewayHttp http;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  setUp(() {
    http = FakeGatewayHttp();
    if (GetIt.I.isRegistered<HttpService>()) {
      GetIt.I.unregister<HttpService>();
    }
    GetIt.I.registerSingleton<HttpService>(http);
  });

  /// The shop the customer app's "Become a seller" form sends, with the
  /// fields a test changes; the rest are the values of become_seller.json.
  Future<Map<String, dynamic>> sendShop({
    AddressNewModel? address,
    String? logo,
    String? background,
    double deliveryFrom = 30.0,
    double deliveryTo = 60.0,
  }) async {
    final result = await ShopsRepository().createShop(
      tax: 5.0,
      documents: const ['/files/id.pdf'],
      deliveryTo: deliveryTo,
      deliveryFrom: deliveryFrom,
      deliveryType: 'minute',
      phone: '+27820000000',
      name: 'Bakery',
      category: '',
      description: 'Bread and cakes',
      startPrice: 20.0,
      perKm: 3.5,
      address: address,
      logoImage: logo,
      backgroundImage: background,
    );
    result.when(
      success: (_) {},
      failure: (e, s) => fail('create shop failed: $e'),
    );
    expect(http.calls, hasLength(1));
    expect(http.last.cmd, 'api.shop.create_shop');
    return http.last.payload!['shop_data'] as Map<String, dynamic>;
  }

  group('ShopsRepository.createShop sends the server words', () {
    test('shop_data is the become_seller.json map', () async {
      final sent = await sendShop(
        address: AddressNewModel(
          address: AddressInformation(address: '1 Main Road, Musina'),
          location: [-22.34, 30.04],
        ),
        logo: '/files/logo.png',
        background: '/files/shop.png',
      );
      final expected = jsonDecode(
        File('test/support/become_seller.json').readAsStringSync(),
      );
      expect(jsonDecode(jsonEncode(sent)), expected);
    });

    test('with no address, logo or background those keys are left out',
        () async {
      final sent = await sendShop();
      expect(sent.containsKey('address'), isFalse);
      expect(sent.containsKey('location'), isFalse);
      expect(sent.containsKey('logo'), isFalse);
      expect(sent.containsKey('cover_photo'), isFalse);
      expect(sent.containsKey('category'), isFalse);
    });

    test('an address whose location is empty sends no location', () async {
      final sent = await sendShop(
        address: AddressNewModel(
          address: AddressInformation(address: '1 Main Road, Musina'),
          location: [],
        ),
      );
      expect(sent['address'], '1 Main Road, Musina');
      expect(sent.containsKey('location'), isFalse);
    });

    test('a delivery time of 7.5 goes as "7.5"', () async {
      final sent = await sendShop(deliveryFrom: 7.5);
      expect(sent['delivery_time_from'], '7.5');
      expect(sent['delivery_time_to'], '60');
    });

    test('none of the old words is ever sent', () async {
      await sendShop(
        address: AddressNewModel(
          address: AddressInformation(address: '1 Main Road, Musina'),
          location: [-22.34, 30.04],
        ),
        logo: '/files/logo.png',
        background: '/files/shop.png',
      );
      final keys = _allKeys(http.last.payload);
      for (final old in const [
        'name',
        'start_price',
        'per_km',
        'delivery_from',
        'delivery_to',
        'delivery_type',
        'background',
      ]) {
        expect(keys.contains(old), isFalse, reason: '"$old" was sent');
      }
    });
  });
}
