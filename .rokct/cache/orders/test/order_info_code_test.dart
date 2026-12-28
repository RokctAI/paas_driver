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

// The order's hand-over code on the order check screen: shown with its
// "Tell this code to driver" line when the order has one, and absent (with
// no stray "null") when it does not.

import 'package:base_sdk/src/application/order/order_notifier.dart';
import 'package:base_sdk/src/application/order/order_provider.dart';
import 'package:base_sdk/src/application/order/order_state.dart';
import 'package:base_sdk/src/domain/interface/cart.dart';
import 'package:base_sdk/src/domain/interface/draw.dart';
import 'package:base_sdk/src/domain/interface/orders.dart';
import 'package:base_sdk/src/domain/interface/payments.dart';
import 'package:base_sdk/src/domain/interface/shops.dart';
import 'package:base_sdk/src/models/data/order_active_model.dart';
import 'package:base_sdk/src/services/app_helpers.dart';
import 'package:base_sdk/src/services/local_storage.dart';
import 'package:base_sdk/src/services/tr_keys.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orders_sdk/src/common/presentation/pages/order/order_check/widgets/order_info.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The notifier's repositories are never called by OrderInfo, so each one is
/// a Fake that would fail loudly if anything reached for it.
class _NoOrders extends Fake implements OrdersRepositoryFacade {}

class _NoShops extends Fake implements ShopsRepositoryFacade {}

class _NoPayments extends Fake implements PaymentsRepositoryFacade {}

class _NoCart extends Fake implements CartRepositoryFacade {}

class _NoDraw extends Fake implements DrawRepositoryFacade {}

/// Starts already holding [order] in its state, so no network is involved.
class _SeededOrderNotifier extends OrderNotifier {
  _SeededOrderNotifier(OrderActiveModel order)
    : super(_NoOrders(), _NoShops(), _NoPayments(), _NoCart(), _NoDraw()) {
    state = OrderState(orderData: order);
  }
}

OrderActiveModel _order({String? otp}) => OrderActiveModel(
  id: '2417',
  otp: otp,
  createdAt: DateTime(2026, 8, 30, 14, 31),
);

Widget _host(OrderActiveModel order) => ProviderScope(
  overrides: [orderProvider.overrideWith((ref) => _SeededOrderNotifier(order))],
  child: ScreenUtilInit(
    designSize: const Size(1280, 900),
    builder: (_, __) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: const OrderInfo()),
      ),
    ),
  ),
);

/// Looked up through the same translation call the widget makes, so the test
/// does not depend on the English wording.
String _tellLine() => AppHelpers.getTranslation(TrKeys.tellThisCodeToDriver);

Future<void> _expectNoCode(WidgetTester tester, OrderActiveModel order) async {
  await tester.pumpWidget(_host(order));
  expect(find.textContaining('2417'), findsOneWidget); // the page is there
  expect(find.text(_tellLine()), findsNothing);
  expect(find.textContaining('null'), findsNothing);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStorage.init();
  });

  testWidgets('shows the tell-the-driver line and the code, once each', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_order(otp: '4821')));

    expect(find.text(_tellLine()), findsOneWidget);
    expect(find.text('4821'), findsOneWidget);
  });

  testWidgets('a null code shows neither the line nor a code', (tester) async {
    await _expectNoCode(tester, _order());
  });

  testWidgets('an empty code shows neither the line nor a code', (tester) async {
    await _expectNoCode(tester, _order(otp: ''));
  });
}
