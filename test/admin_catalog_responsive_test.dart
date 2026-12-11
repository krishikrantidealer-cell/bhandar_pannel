import 'dart:convert';
import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/banners/banner_bloc.dart';
import 'package:bhandar_pannel/logic/categories/category_bloc.dart';
import 'package:bhandar_pannel/logic/collections/collection_bloc.dart';
import 'package:bhandar_pannel/logic/products/product_bloc.dart';
import 'package:bhandar_pannel/logic/theme/theme_bloc.dart';
import 'package:bhandar_pannel/presentation/views/products_view.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const resources = ['products', 'categories', 'collections', 'banners'];
  for (final (tab, resource) in resources.indexed) {
    testWidgets('populated $resource tab fits a phone with larger text',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = BhandarApiService(
          apiClient: ApiClient(
              baseUrl: 'http://localhost',
              httpClient: MockClient((request) async {
                final name = request.url.pathSegments[1];
                if (name == 'products' &&
                    request.url.queryParameters['limit'] == '100') {
                  final page = int.parse(request.url.queryParameters['page']!);
                  return http.Response(
                      jsonEncode({
                        'products': [
                          {
                            '_id': 'product-$page',
                            'title': 'Picker product $page'
                          },
                        ],
                        'page': page,
                        'pages': 2,
                        'limit': 100,
                        'total': 2,
                      }),
                      200);
                }
                final row = {
                  '_id': '0123456789abcdef01234567',
                  'title': 'Example $name',
                  'name': 'Example $name',
                  'status': 'ACTIVE',
                  'type': 'HOME',
                  'isActive': true,
                  'variants': [],
                  'subcategories': [],
                  'subCollections': [],
                };
                return http.Response(
                    jsonEncode({
                      'success': true,
                      'page': 1,
                      'pages': 1,
                      'limit': 25,
                      'total': 1,
                      name: [row],
                      'data': [row],
                    }),
                    200);
              })));
      final repository = BhandarRepository(apiService: api);
      await tester.pumpWidget(RepositoryProvider.value(
          value: repository,
          child: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => ThemeBloc(prefs: prefs)),
              BlocProvider(create: (_) => ProductBloc(repository: repository)),
              BlocProvider(create: (_) => CategoryBloc(repository: repository)),
              BlocProvider(
                  create: (_) => CollectionBloc(repository: repository)),
              BlocProvider(create: (_) => BannerBloc(repository: repository)),
            ],
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context)
                      .copyWith(textScaler: const TextScaler.linear(1.25)),
                  child: child!),
              home: ProductsView(initialTabIndex: tab),
            ),
          )));
      for (var frame = 0; frame < 6; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.textContaining('Example $resource'), findsWidgets);
      if (resource == 'categories') {
        final manage = find.text('Manage products').first;
        await tester.ensureVisible(manage);
        await tester.pumpAndSettle();
        await tester.tap(manage);
        await tester.pumpAndSettle();
        final search = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        );
        await tester.enterText(search, 'Picker product 2');
        await tester.pumpAndSettle();
        expect(
            find.descendant(
                of: find.byType(CheckboxListTile),
                matching: find.text('Picker product 2')),
            findsOneWidget);
        await tester.tap(find.text('Select Results'));
        await tester.pumpAndSettle();
        await tester.enterText(search, 'Picker product 1');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Select Results'));
        await tester.pumpAndSettle();
        expect(find.text('2 of 2 products selected'), findsOneWidget);
      }
    });
  }
}
