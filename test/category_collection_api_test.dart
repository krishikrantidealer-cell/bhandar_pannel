import 'dart:convert';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/models/category_model.dart';
import 'package:bhandar_pannel/models/collection_model.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Admin category and collection contracts', () {
    test('ApiClient preserves structured conflict codes', () async {
      final apiClient = ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: MockClient((_) async => http.Response(
              jsonEncode({
                'success': false,
                'code': 'SLUG_CONFLICT',
                'message': 'Request conflicts with the current resource state',
              }),
              409,
            )),
      );
      ApiException? caught;
      try {
        await apiClient.get('/api/categories');
      } on ApiException catch (error) {
        caught = error;
      }
      expect(caught?.statusCode, 409);
      expect(caught?.code, 'SLUG_CONFLICT');
    });
    test('category serializer sends only backend fields and server child IDs',
        () {
      final category = CategoryModel(
        id: 'draft-only-id',
        name: 'Crop Care',
        slug: 'crop-care',
        title: 'Crop Care Range',
        bannerImage: 'https://media.example/banner.webp',
        mainImage: 'https://media.example/main.webp',
        displayOrder: 3,
        isActive: false,
        subCategories: [
          CategorySubcategoryModel(
            id: '0123456789abcdef01234567',
            name: 'Fungicide',
            displayOrder: 2,
            isActive: false,
          ),
          CategorySubcategoryModel(id: '', name: 'New child'),
        ],
      );

      final json = category.toJson();
      expect(
          json.keys,
          containsAll([
            'name',
            'slug',
            'bannerTitle',
            'bannerImage',
            'mainImage',
            'displayOrder',
            'isActive',
            'subCategories',
          ]));
      expect(json.containsKey('title'), isFalse);
      expect(json.containsKey('iconImage'), isFalse);
      expect(json.containsKey('stripBanner'), isFalse);
      expect(json.containsKey('productsCount'), isFalse);
      expect(json.containsKey('_id'), isFalse);
      final children = json['subCategories'] as List<Map<String, dynamic>>;
      expect(children.first['_id'], '0123456789abcdef01234567');
      expect(children.last.containsKey('_id'), isFalse);
    });

    test('collection serializer omits frontend-only counts and draft IDs', () {
      const collection = CollectionModel(
        id: 'draft-only-id',
        name: 'Shop by Crop',
        slug: 'shop-by-crop',
        bannerImage: 'https://media.example/banner.webp',
        stripBanner: 'https://media.example/strip.webp',
        headingType: 'strip_banner',
        priority: 4,
        subCollections: [
          SubCollectionModel(
            id: 'abcdefabcdefabcdefabcdef',
            name: 'Rice',
            slug: 'rice',
            count: '99 Products',
            productsCount: 99,
          ),
          SubCollectionModel(id: 'wheat', name: 'Wheat', slug: 'wheat'),
        ],
      );

      final json = collection.toJson();
      expect(json['stripBanner'], 'https://media.example/strip.webp');
      expect(json['headingType'], 'strip_banner');
      expect(json['showInCollections'], isTrue);
      expect(json.containsKey('image'), isFalse);
      expect(json.containsKey('imageUrl'), isFalse);
      expect(json.containsKey('productsCount'), isFalse);
      expect(json.containsKey('_id'), isFalse);
      final children = json['subCollections'] as List<Map<String, dynamic>>;
      expect(children.first['_id'], 'abcdefabcdefabcdefabcdef');
      expect(children.first.containsKey('count'), isFalse);
      expect(children.last.containsKey('_id'), isFalse);
    });

    test(
        'admin lists use authenticated database-backed endpoints and retain inactive entries',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/categories/admin') {
          return http.Response(
              jsonEncode({
                'success': true,
                'categories': [
                  {
                    '_id': '0123456789abcdef01234567',
                    'name': 'Dormant',
                    'slug': 'dormant',
                    'isActive': false,
                    'displayOrder': 2,
                    'subCategories': [
                      {
                        '_id': 'abcdefabcdefabcdefabcdef',
                        'name': 'Old crop',
                        'slug': 'old-crop',
                        'isActive': false
                      }
                    ],
                  }
                ],
              }),
              200);
        }
        if (request.url.path == '/api/collections/admin') {
          return http.Response(
              jsonEncode({
                'success': true,
                'collections': [
                  {
                    '_id': '1123456789abcdef01234567',
                    'name': 'Dormant crops',
                    'slug': 'dormant-crops',
                    'isActive': false,
                    'stripBanner': 'https://media.example/strip.webp',
                    'headingType': 'strip_banner',
                    'productsCount': 1,
                    'subCollections': [
                      {
                        '_id': 'bbbcdefabcdefabcdefabcde',
                        'name': 'Rice',
                        'slug': 'rice',
                        'isActive': false,
                        'productsCount': 1,
                        'count': '1 Product'
                      }
                    ],
                  }
                ],
              }),
              200);
        }
        return http.Response('{}', 404);
      });
      final apiClient = ApiClient(
          baseUrl: 'http://localhost:8080',
          authToken: 'admin-session',
          httpClient: client);
      final service = BhandarApiService(apiClient: apiClient);

      final categories = await service.getCategories();
      final collections = await service.getCollections();

      expect(categories.single.isActive, isFalse);
      expect(categories.single.subCategories.single.isActive, isFalse);
      expect(collections.single.isActive, isFalse);
      expect(collections.single.productsCount, 1);
      expect(collections.single.subCollections.single.productsCount, 1);
      expect(requests.map((request) => request.url.path), [
        '/api/categories/admin',
        '/api/collections/admin',
      ]);
      expect(
          requests.every(
              (request) => request.url.queryParameters['limit'] == '500'),
          isTrue);
      expect(
          requests.every((request) =>
              request.headers['authorization'] == 'Bearer admin-session'),
          isTrue);
    });

    test(
        'version is omitted on create, parsed from server response, preserved in copyWith, and sent on update',
        () {
      final created = CategoryModel(
        id: '',
        name: 'Seeds',
        slug: 'seeds',
      );
      expect(created.toJson().containsKey('version'), isFalse);

      final loaded = CategoryModel.fromJson({
        '_id': '0123456789abcdef01234567',
        'name': 'Seeds',
        'slug': 'seeds',
        'version': 4,
        'subCategories': [
          {'_id': 'abcdefabcdefabcdefabcdef', 'name': 'Hybrid'}
        ],
      });
      expect(loaded.version, 4);
      expect(loaded.subCategories.single.isActive, isTrue);
      expect(loaded.copyWith(name: 'Updated Seeds').toJson()['version'], 4);

      final loadedCol = CollectionModel.fromJson({
        '_id': '1123456789abcdef01234567',
        'name': 'Crops',
        'slug': 'crops',
        'version': 7,
      });
      expect(loadedCol.version, 7);
      expect(loadedCol.showInCollections, isTrue);
      expect(loadedCol.copyWith(showInCollections: false).toJson()['showInCollections'], isFalse);
      expect(loadedCol.copyWith(isActive: false).toJson()['version'], 7);
    });

    test(
        'getAdminCategoriesPage and getAdminCollectionsPage parse pagination metadata and handle 409 conflicts',
        () async {
      final client = MockClient((request) async {
        if (request.url.path == '/api/categories/admin') {
          return http.Response(
              jsonEncode({
                'success': true,
                'categories': [
                  {
                    '_id': '0123456789abcdef01234567',
                    'name': 'Seeds',
                    'slug': 'seeds',
                    'version': 2
                  }
                ],
                'total': 12,
                'page': 2,
                'limit': 5,
                'pages': 3,
              }),
              200);
        }
        if (request.url.path == '/api/collections/admin') {
          return http.Response(
              jsonEncode({
                'success': true,
                'collections': [
                  {
                    '_id': '1123456789abcdef01234567',
                    'name': 'Crops',
                    'slug': 'crops',
                    'version': 5
                  }
                ],
                'total': 6,
                'page': 1,
                'limit': 5,
                'pages': 2,
              }),
              200);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/api/categories/0123456789abcdef01234567') {
          return http.Response(
              jsonEncode({
                'success': false,
                'message':
                    'Category has changed since you loaded it. Refresh and retry.',
              }),
              409);
        }
        return http.Response('{}', 404);
      });
      final apiClient = ApiClient(
          baseUrl: 'http://localhost:8080',
          authToken: 'admin-session',
          httpClient: client);
      final service = BhandarApiService(apiClient: apiClient);

      final catPage = await service.getAdminCategoriesPage(
          page: 2, limit: 5, status: 'ALL', search: 'seed');
      expect(catPage.total, 12);
      expect(catPage.page, 2);
      expect(catPage.pages, 3);
      expect(catPage.categories.single.version, 2);

      final colPage = await service.getAdminCollectionsPage(page: 1, limit: 5);
      expect(colPage.total, 6);
      expect(colPage.pages, 2);
      expect(colPage.collections.single.version, 5);

      await expectLater(
        () => service.updateCategory(
            '0123456789abcdef01234567', {'name': 'Seeds', 'version': 1}),
        throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'statusCode', 409)),
      );
    });
    test(
        'admin category and collection loaders fetch every server-reported page',
        () async {
      final requests = <http.Request>[];
      final client = MockClient((request) async {
        requests.add(request);
        final isCategory = request.url.path == '/api/categories/admin';
        final isCollection = request.url.path == '/api/collections/admin';
        if (!isCategory && !isCollection) return http.Response('{}', 404);
        final page =
            int.tryParse(request.url.queryParameters['page'] ?? '1') ?? 1;
        final prefix = isCategory ? 'category' : 'collection';
        final itemCount = page < 11 ? 500 : 1;
        final payload = <String, dynamic>{
          'success': true,
          'total': 5001,
          'page': page,
          'limit': 500,
          'pages': 11,
        };
        payload[isCategory ? 'categories' : 'collections'] =
            List.generate(itemCount, (index) {
          final itemNumber = (page - 1) * 500 + index + 1;
          final itemName = [prefix, itemNumber.toString()].join('-');
          return {'name': itemName, 'slug': itemName};
        });
        return http.Response(jsonEncode(payload), 200);
      });
      final service = BhandarApiService(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:8080',
          authToken: 'admin-session',
          httpClient: client,
        ),
      );

      final categories = await service.getCategories();
      final collections = await service.getCollections();

      expect(categories, hasLength(5001));
      expect(categories.last.name, 'category-5001');
      expect(collections, hasLength(5001));
      expect(collections.last.name, 'collection-5001');
      expect(
          requests
              .where((request) => request.url.path == '/api/categories/admin'),
          hasLength(11));
      expect(
          requests
              .where((request) => request.url.path == '/api/collections/admin'),
          hasLength(11));
      expect(
          requests.every(
              (request) => request.url.queryParameters['limit'] == '500'),
          isTrue);
    });
  });
}
