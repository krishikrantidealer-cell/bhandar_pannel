import 'dart:async';
import 'dart:convert';
import 'package:bhandar_pannel/models/product_model.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/categories/category_bloc.dart';
import 'package:bhandar_pannel/logic/collections/collection_bloc.dart';
import 'package:bhandar_pannel/logic/products/product_bloc.dart';
import 'package:bhandar_pannel/logic/products/product_event.dart';
import 'package:bhandar_pannel/logic/products/product_state.dart';
import 'package:bhandar_pannel/logic/theme/theme_bloc.dart';
import 'package:bhandar_pannel/presentation/views/product_edit_view.dart';

void main() {
  test('product routes accept JSON restored from browser history', () {
    final extra = jsonDecode('{"_id":"test-product","title":"Test product"}');
    final product = ProductModel.fromRouteExtra(extra, 'test-product');
    expect(product?.title, 'Test product');
    expect(ProductModel.fromRouteExtra(product, 'test-product'), same(product));
    expect(ProductModel.fromRouteExtra(extra, 'different-product'), isNull);
    expect(ProductModel.fromRouteExtra(null, 'test-product'), isNull);
  });
  test('product list keeps the 500-item limit and parses returned products',
      () async {
    Uri? requestedUri;
    final client = ApiClient(
      baseUrl: 'http://localhost:8080',
      httpClient: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'total': 1,
            'products': [
              {
                '_id': 'product-1',
                'title': 'Neem Oil',
                'status': 'ACTIVE',
                'categoryId': 'category-1',
                'variants': [],
              },
            ],
          }),
          200,
        );
      }),
    );

    final products = await BhandarApiService(apiClient: client).getProducts();

    expect(requestedUri?.path, '/api/products/admin');
    expect(requestedUri?.queryParameters['limit'], '500');
    expect(products, hasLength(1));
    expect(products.single.title, 'Neem Oil');
  });

  testWidgets(
      'narrow product editor keeps decimals and retries inventory safely',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const productId = '0123456789abcdef01234567';
    const variantId = '0123456789abcdef01234568';
    const categoryId = '0123456789abcdef01234569';
    var stock = 3;
    Map<String, dynamic>? update;
    final adjustments = <Map<String, dynamic>>[];
    Map<String, dynamic> product() => {
          '_id': productId,
          'title':
              'Test product with a long title fitting the narrow catalog editor',
          'status': 'DRAFT',
          'categoryId': categoryId,
          'variants': [
            {
              '_id': variantId,
              'label': 'Pack',
              'sku': 'TEST-PACK',
              'isActive': true,
              'isDefault': true,
              'stock': stock,
              'packSize': 1,
              'packSizeUnit': 'kg',
              'productWeight': 500,
              'productWeightUnit': 'g',
              'dimensions': {
                'length': 10,
                'width': 8,
                'height': 5,
                'unit': 'mm'
              },
              'displayRate': 99.75,
              'printedMrp': 120.5,
              'pricePerBaseUnit': 199.5,
            },
          ],
        };
    http.Response json(Map<String, dynamic> body, [int status = 200]) =>
        http.Response(jsonEncode(body), status);
    final repository = BhandarRepository(
        apiService: BhandarApiService(
      apiClient: ApiClient(
          baseUrl: 'http://localhost:8080',
          httpClient: MockClient((request) async {
            final path = request.url.path;
            if (path == '/api/products/admin') {
              return json({
                'products': [product()]
              });
            }
            if (path == '/api/categories/admin') {
              return json({
                'categories': [
                  {
                    '_id': categoryId,
                    'name': 'Test Category',
                    'slug': 'test-category'
                  }
                ]
              });
            }
            if (path == '/api/collections/admin') {
              return json({'collections': []});
            }
            if (path.endsWith('/stock-adjustments') &&
                request.method == 'POST') {
              adjustments.add(jsonDecode(request.body) as Map<String, dynamic>);
              if (adjustments.length == 1) {
                return json({'message': 'Connection interrupted'}, 503);
              }
              stock = 7;
              return json({'success': true, 'stock': stock}, 201);
            }
            if (path.endsWith('/stock-adjustments')) {
              return json({
                'adjustments': [
                  {
                    'delta': 4,
                    'previousStock': 3,
                    'newStock': 7,
                    'reason': 'Fixture receipt'
                  }
                ]
              });
            }
            if (path == '/api/products/$productId' && request.method == 'PUT') {
              update = jsonDecode(request.body) as Map<String, dynamic>;
              return json({'product': product()});
            }
            return json({'message': 'Unexpected call'}, 404);
          })),
    ));
    final router = GoRouter(initialLocation: '/edit', routes: [
      GoRoute(
          path: '/edit',
          builder: (_, __) =>
              const Scaffold(body: ProductEditView(productId: productId))),
      GoRoute(
          path: '/products',
          builder: (_, __) => const Scaffold(body: Text('Catalog returned'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(RepositoryProvider.value(
      value: repository,
      child: MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => ThemeBloc(prefs: prefs)),
            BlocProvider(create: (_) => ProductBloc(repository: repository)),
            BlocProvider(create: (_) => CategoryBloc(repository: repository)),
            BlocProvider(create: (_) => CollectionBloc(repository: repository)),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: const [
              quill.FlutterQuillLocalizations.delegate
            ],
          )),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('99.75'), findsOneWidget);
    await tester.ensureVisible(find.text('Adjust stock'));
    await tester.tap(find.text('Adjust stock'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    final inputs =
        find.descendant(of: dialog, matching: find.byType(TextFormField));
    await tester.enterText(inputs.at(0), '4');
    await tester.enterText(inputs.at(1), 'Fixture receipt');
    await tester.tap(find.text('Save adjustment'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not confirm the adjustment'),
        findsOneWidget);
    await tester.tap(find.text('Save adjustment'));
    await tester.pumpAndSettle();
    expect(adjustments, hasLength(2));
    expect(adjustments.last['adjustmentId'], adjustments.first['adjustmentId']);
    expect(find.text('Stock: 7'), findsOneWidget);
    await tester.ensureVisible(find.text('History'));
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('4 units · 3 → 7'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    final variant = (update!['variants'] as List).single as Map;
    expect(variant['displayRate'], 99.75);
    expect(variant['productWeightUnit'], 'g');
    expect(variant['dimensions'],
        {'length': 1.0, 'width': 0.8, 'height': 0.5, 'unit': 'cm'});
    expect(variant.containsKey('stock'), isFalse);
    expect(find.text('Catalog returned'), findsOneWidget);
  });

  test(
      'getAdminProductsPage sends backend-supported query params and parses pagination',
      () async {
    Uri? requestedUri;
    const categoryId = '0123456789abcdef01234569';
    final client = ApiClient(
      baseUrl: 'http://localhost:8080',
      httpClient: MockClient((request) async {
        requestedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'total': 520,
            'page': 3,
            'limit': 25,
            'pages': 21,
            'products': [
              {
                '_id': '0123456789abcdef01234567',
                'title': 'Neem Oil',
                'hsnCode': '38089290',
                'technicalName': 'Azadirachtin',
                'status': 'ACTIVE',
                'version': 2,
                'categoryId': categoryId,
                'variants': [
                  {
                    '_id': '0123456789abcdef01234568',
                    'label': '1 L',
                    'sku': 'NO-1L',
                    'displayRate': 250,
                    'printedMrp': 300,
                    'gstPercentage': 18,
                    'stock': 10,
                    'shippingChargeOverride': 0,
                    'codChargeOverride': null,
                    'isDefault': true,
                    'isActive': true,
                  }
                ],
              },
            ],
          }),
          200,
        );
      }),
    );

    final result =
        await BhandarApiService(apiClient: client).getAdminProductsPage(
      page: 3,
      limit: 25,
      categoryId: categoryId,
      status: 'ACTIVE',
      availability: 'LOW_STOCK',
      featured: true,
      includeDeleted: true,
      search: 'Neem',
      sort: 'title_asc',
    );

    expect(requestedUri?.path, '/api/products/admin');
    expect(requestedUri?.queryParameters['page'], '3');
    expect(requestedUri?.queryParameters['limit'], '25');
    expect(requestedUri?.queryParameters['categoryId'], categoryId);
    expect(requestedUri?.queryParameters.containsKey('category'), isFalse);
    expect(requestedUri?.queryParameters['status'], 'ACTIVE');
    expect(requestedUri?.queryParameters['availability'], 'LOW_STOCK');
    expect(requestedUri?.queryParameters['featured'], 'true');
    expect(requestedUri?.queryParameters['includeDeleted'], 'true');
    expect(requestedUri?.queryParameters['search'], 'Neem');
    expect(requestedUri?.queryParameters['sort'], 'title_asc');
    expect(result.total, 520);
    expect(result.pages, 21);
    expect(result.products.single.hsnCode, '38089290');
    expect(result.products.single.technicalName, 'Azadirachtin');
    expect(result.products.single.version, 2);
    expect(result.products.single.variants.single.gstPercentage, 18);
    expect(result.products.single.variants.single.shippingChargeOverride, 0);
    expect(result.products.single.variants.single.codChargeOverride, isNull);
  });

  test('ProductBloc paginates beyond 500 and restores soft-deleted products',
      () async {
    var restoreCalled = false;
    final client = ApiClient(
      baseUrl: 'http://localhost:8080',
      httpClient: MockClient((request) async {
        if (request.url.path == '/api/products/admin') {
          final page = int.parse(request.url.queryParameters['page'] ?? '1');
          return http.Response(
            jsonEncode({
              'success': true,
              'total': 520,
              'page': page,
              'limit': 25,
              'pages': 21,
              'products': [
                {
                  '_id': '0123456789abcdef01234567',
                  'title': 'Page $page Product',
                  'status': 'INACTIVE',
                  'isDeleted': true,
                  'categoryId': '0123456789abcdef01234569',
                  'variants': [],
                }
              ],
            }),
            200,
          );
        }
        if (request.url.path ==
                '/api/products/admin/0123456789abcdef01234567/restore' &&
            request.method == 'PATCH') {
          restoreCalled = true;
          return http.Response(
            jsonEncode({
              'success': true,
              'product': {
                '_id': '0123456789abcdef01234567',
                'title': 'Restored Product',
                'status': 'INACTIVE',
                'isDeleted': false,
                'categoryId': '0123456789abcdef01234569',
                'variants': [],
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      }),
    );

    final bloc = ProductBloc(
      repository:
          BhandarRepository(apiService: BhandarApiService(apiClient: client)),
    );
    await bloc.stream.firstWhere((s) => s.status == ProductStatus.success);
    expect(bloc.state.total, 520);
    expect(bloc.state.pages, 21);

    bloc.add(const LoadProductsPage(page: 21));
    final page21 = await bloc.stream
        .firstWhere((s) => s.status == ProductStatus.success && s.page == 21);
    expect(page21.allProducts.single.title, 'Page 21 Product');

    bloc.add(const RestoreProductEvent('0123456789abcdef01234567'));
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(restoreCalled, isTrue);
    await bloc.close();
  });
  test(
      'a completed product edit refreshes the current filter and ignores an older load',
      () async {
    final oldRequest = Completer<http.Response>();
    final oldStarted = Completer<void>();
    final write = Completer<http.Response>();
    final writeStarted = Completer<void>();
    final product = {
      '_id': '0123456789abcdef01234567',
      'title': 'Neem Oil',
      'status': 'ACTIVE',
      'variants': [],
    };
    http.Response page({required bool empty}) => http.Response(
        jsonEncode({
          'total': empty ? 0 : 1,
          'page': 1,
          'limit': 25,
          'pages': empty ? 0 : 1,
          'products': empty ? [] : [product],
        }),
        200);
    var filteredLoads = 0;
    final client = ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((request) async {
          if (request.method == 'PUT') {
            writeStarted.complete();
            return write.future;
          }
          if (request.url.queryParameters['search'] == 'Neem') {
            filteredLoads++;
            if (filteredLoads == 1) {
              oldStarted.complete();
              return oldRequest.future;
            }
            return page(empty: true);
          }
          return page(empty: false);
        }));
    final bloc = ProductBloc(
        repository: BhandarRepository(
            apiService: BhandarApiService(apiClient: client)));
    addTearDown(() async {
      if (!oldRequest.isCompleted) oldRequest.complete(page(empty: false));
      if (!write.isCompleted) write.complete(http.Response('{}', 500));
      await bloc.close();
    });
    final initial = await bloc.stream
        .firstWhere((s) => s.status == ProductStatus.success)
        .timeout(const Duration(seconds: 5));
    bloc.add(UpdateProductEvent(initial.allProducts.single));
    await writeStarted.future.timeout(const Duration(seconds: 5));
    bloc.add(const SearchProducts('Neem'));
    await oldStarted.future.timeout(const Duration(seconds: 5));
    final refreshed = bloc.stream.firstWhere(
        (s) => s.status == ProductStatus.success && s.searchQuery == 'Neem');
    write.complete(http.Response(
        jsonEncode({
          'product': {...product, 'title': 'Changed title'}
        }),
        200));
    final result = await refreshed.timeout(const Duration(seconds: 5));
    expect(result.allProducts, isEmpty);
    expect(result.total, 0);
    expect(filteredLoads, 2);

    oldRequest.complete(page(empty: false));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.allProducts, isEmpty);
    expect(bloc.state.searchQuery, 'Neem');
  });
}
