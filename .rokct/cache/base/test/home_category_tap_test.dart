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

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:base_sdk/src/application/home/home_notifier.dart';
import 'package:base_sdk/src/domain/interface/banners.dart';
import 'package:base_sdk/src/domain/interface/brands.dart';
import 'package:base_sdk/src/domain/interface/categories.dart';
import 'package:base_sdk/src/domain/interface/products.dart';
import 'package:base_sdk/src/domain/interface/shops.dart';
import 'package:base_sdk/src/handlers/api_result.dart';
import 'package:base_sdk/src/models/data/meta.dart';
import 'package:base_sdk/src/models/data/shop_data.dart';
import 'package:base_sdk/src/models/response/categories_paginate_response.dart';
import 'package:base_sdk/src/models/response/shops_paginate_response.dart';

const _connectivityChannel =
    MethodChannel('dev.fluttercommunity.plus/connectivity');

/// Stubs the connectivity_plus radio check so the home thinks it is online.
void _stubRadio(List<String> results) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_connectivityChannel, (call) async {
    if (call.method == 'check') return results;
    return null;
  });
}

/// Three categories, ids cat-a, cat-b and cat-c.
List<CategoryData> _threeCategories() => [
      CategoryData(id: 'cat-a'),
      CategoryData(id: 'cat-b'),
      CategoryData(id: 'cat-c'),
    ];

/// A shops answer with one shop per id. Two or more ids keep the home from
/// navigating to a shop page, which needs a router.
ApiResult<ShopsPaginateResponse> _shops(List<String> ids, {int? total}) {
  return ApiResult<ShopsPaginateResponse>.success(
    data: ShopsPaginateResponse(
      data: [for (final id in ids) ShopData(id: id)],
      meta: Meta(total: total ?? ids.length),
    ),
  );
}

List<String?> _ids(List<ShopData> shops) => [for (final s in shops) s.id];

class _CategoriesFake implements CategoriesRepositoryFacade {
  @override
  Future<ApiResult<CategoriesPaginateResponse>> getAllCategories({
    required int page,
  }) async {
    return ApiResult<CategoriesPaginateResponse>.success(
      data: CategoriesPaginateResponse(data: _threeCategories()),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// One request for shops, answered later by the test.
class _ShopsCall {
  _ShopsCall(this.categoryId, this.page);

  final String? categoryId;
  final int page;
  final Completer<ApiResult<ShopsPaginateResponse>> answer = Completer();
}

class _ShopsFake implements ShopsRepositoryFacade {
  final List<_ShopsCall> calls = [];

  @override
  Future<ApiResult<ShopsPaginateResponse>> getShopFilter({
    String? categoryId,
    required int page,
    String? subCategoryId,
  }) {
    final call = _ShopsCall(categoryId, page);
    calls.add(call);
    return call.answer.future;
  }

  /// Answers the oldest request for [categoryId] that is still waiting.
  void reply(String categoryId, ApiResult<ShopsPaginateResponse> result) {
    final call = calls.firstWhere(
      (c) => c.categoryId == categoryId && !c.answer.isCompleted,
    );
    call.answer.complete(result);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BannersFake implements BannersRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ProductsFake implements ProductsRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BrandsFake implements BrandsRepositoryFacade {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

HomeNotifier _notifier(_CategoriesFake categories, _ShopsFake shops) {
  return HomeNotifier(
    categories,
    _BannersFake(),
    shops,
    _ProductsFake(),
    _BrandsFake(),
  );
}

/// Pumps a screen with a context under MaterialApp (for the overlay and
/// navigator) and an attached RefreshController.
Future<BuildContext> _pumpHome(
  WidgetTester tester,
  RefreshController controller,
) async {
  late BuildContext context;
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, __) => MaterialApp(
        home: SmartRefresher(
          controller: controller,
          enablePullDown: true,
          enablePullUp: true,
          child: ListView(
            children: [
              Builder(
                builder: (ctx) {
                  context = ctx;
                  return const SizedBox(height: 400);
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
  return context;
}

/// Lets the platform channel and the awaited futures finish.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(Duration.zero);
  }
}

Future<void> _loadCategories(
  WidgetTester tester,
  HomeNotifier notifier,
  BuildContext context,
) async {
  await notifier.fetchCategories(context);
  await _settle(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_connectivityChannel, null);
  });

  testWidgets('Loading categories asks for no shops, even after a second',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context =
        await _pumpHome(tester, RefreshController());

    await notifier.fetchCategories(context);
    await tester.pump(const Duration(seconds: 1));

    expect(notifier.state.categories, hasLength(3));
    expect(shops.calls, isEmpty);
  });

  testWidgets('Refreshing categories asks for no shops', (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final controller = RefreshController();
    final context = await _pumpHome(tester, controller);

    await notifier.fetchCategoriesPage(context, controller, isRefresh: true);
    await tester.pump(const Duration(seconds: 1));

    expect(notifier.state.categories, hasLength(3));
    expect(shops.calls, isEmpty);
  });

  testWidgets('Loading the next page of categories asks for no shops',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final controller = RefreshController();
    final context = await _pumpHome(tester, controller);

    await notifier.fetchCategoriesPage(context, controller);
    await tester.pump(const Duration(seconds: 1));

    expect(shops.calls, isEmpty);
  });

  testWidgets('Tapping a category asks once for its shops on page 1',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context = await _pumpHome(tester, RefreshController());
    await _loadCategories(tester, notifier, context);

    notifier.setSelectCategory(0, context);
    await _settle(tester);

    expect(shops.calls, hasLength(1));
    expect(shops.calls.single.categoryId, 'cat-a');
    expect(shops.calls.single.page, 1);
    expect(notifier.state.selectIndexCategory, 0);
    expect(notifier.state.isSelectCategoryLoading, -1);

    shops.reply('cat-a', _shops(['a1', 'a2'], total: 7));
    await _settle(tester);

    expect(notifier.state.isSelectCategoryLoading, 1);
    expect(_ids(notifier.state.filterShops), ['a1', 'a2']);
    expect(notifier.state.totalShops, 7);
  });

  testWidgets('Tapping the open category closes it and asks nothing',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context = await _pumpHome(tester, RefreshController());
    await _loadCategories(tester, notifier, context);

    notifier.setSelectCategory(0, context);
    await _settle(tester);
    shops.reply('cat-a', _shops(['a1', 'a2']));
    await _settle(tester);

    notifier.setSelectCategory(0, context);
    await _settle(tester);

    expect(notifier.state.selectIndexCategory, -1);
    expect(notifier.state.filterShops, isEmpty);
    expect(shops.calls, hasLength(1));
  });

  testWidgets('Tapping a closed category again shows its last shops at once',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context = await _pumpHome(tester, RefreshController());
    await _loadCategories(tester, notifier, context);

    notifier.setSelectCategory(0, context);
    await _settle(tester);
    shops.reply('cat-a', _shops(['a1', 'a2']));
    await _settle(tester);
    notifier.setSelectCategory(0, context); // close
    await _settle(tester);

    notifier.setSelectCategory(0, context); // open again
    await _settle(tester);

    expect(notifier.state.isSelectCategoryLoading, 1);
    expect(_ids(notifier.state.filterShops), ['a1', 'a2']);
    expect(shops.calls, hasLength(2));
    expect(shops.calls.last.categoryId, 'cat-a');
    expect(shops.calls.last.page, 1);
  });

  testWidgets('An answer for an earlier category does not replace the open one',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context = await _pumpHome(tester, RefreshController());
    await _loadCategories(tester, notifier, context);

    notifier.setSelectCategory(0, context);
    notifier.setSelectCategory(1, context);
    await _settle(tester);

    shops.reply('cat-a', _shops(['a1', 'a2']));
    await _settle(tester);

    expect(notifier.state.selectIndexCategory, 1);
    expect(notifier.state.isSelectCategoryLoading, -1);
    expect(notifier.state.filterShops, isEmpty);

    shops.reply('cat-b', _shops(['b1', 'b2']));
    await _settle(tester);

    expect(notifier.state.isSelectCategoryLoading, 1);
    expect(_ids(notifier.state.filterShops), ['b1', 'b2']);
  });

  testWidgets('An earlier category answer after the open one is kept apart',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context = await _pumpHome(tester, RefreshController());
    await _loadCategories(tester, notifier, context);

    notifier.setSelectCategory(0, context);
    notifier.setSelectCategory(1, context);
    await _settle(tester);

    shops.reply('cat-b', _shops(['b1', 'b2']));
    await _settle(tester);
    shops.reply('cat-a', _shops(['a1', 'a2']));
    await _settle(tester);

    expect(notifier.state.selectIndexCategory, 1);
    expect(notifier.state.isSelectCategoryLoading, 1);
    expect(_ids(notifier.state.filterShops), ['b1', 'b2']);
  });

  testWidgets('An answer that arrives after the category closed leaves no shops',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context = await _pumpHome(tester, RefreshController());
    await _loadCategories(tester, notifier, context);

    notifier.setSelectCategory(0, context);
    await _settle(tester);
    notifier.setSelectCategory(0, context); // close while pending
    await _settle(tester);

    shops.reply('cat-a', _shops(['a1', 'a2']));
    await _settle(tester);

    expect(notifier.state.selectIndexCategory, -1);
    expect(notifier.state.filterShops, isEmpty);
  });

  testWidgets('A failed answer ends the loading look for the open category',
      (tester) async {
    _stubRadio(['wifi']);
    final shops = _ShopsFake();
    final notifier = _notifier(_CategoriesFake(), shops);
    final context = await _pumpHome(tester, RefreshController());
    await _loadCategories(tester, notifier, context);

    notifier.setSelectCategory(0, context);
    await _settle(tester);
    expect(notifier.state.isSelectCategoryLoading, -1);

    shops.reply(
      'cat-a',
      ApiResult<ShopsPaginateResponse>.failure(
        error: 'No shops today',
        statusCode: 500,
      ),
    );
    await _settle(tester);

    expect(notifier.state.selectIndexCategory, 0);
    expect(notifier.state.isSelectCategoryLoading, 1);
    expect(notifier.state.filterShops, isEmpty);
    expect(find.text('No shops today'), findsOneWidget);

    // Let the snackbar's timers finish before the test ends.
    await tester.pump(const Duration(seconds: 4));
  });
}
