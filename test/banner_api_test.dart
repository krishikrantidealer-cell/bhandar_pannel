import 'dart:convert';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/models/banner_model.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('Admin banner contract', () {
    test('BannerModel parses displayOrder and backend types accurately', () {
      final banner = BannerModel.fromJson({
        '_id': '65f000000000000000000001',
        'title': 'Exclusive Offer',
        'imageUrl': 'https://media.example/exclusive.webp',
        'type': 'EXCLUSIVE',
        'linkType': 'COLLECTION',
        'linkValue': 'bio-products',
        'displayOrder': 4,
        'isActive': false,
      });

      expect(banner.type, BannerType.exclusive);
      expect(banner.priority, 4);
      expect(banner.linkType, 'COLLECTION');
      expect(banner.linkValue, 'bio-products');
      expect(banner.isActive, isFalse);
    });

    test('BannerModel.toJson sends only backend-writable fields', () {
      final banner = BannerModel(
        id: '65f000000000000000000001',
        title: 'Kharif Promo',
        imageUrl: 'https://media.example/home.webp',
        type: BannerType.home,
        linkType: '',
        linkValue: '',
        priority: 2,
        isActive: true,
      );

      final json = banner.toJson();
      expect(json['type'], 'HOME');
      expect(json['linkType'], 'NONE');
      expect(json['displayOrder'], 2);
      expect(json.containsKey('order'), isFalse);
      expect(json.containsKey('subtitle'), isFalse);
      expect(json.containsKey('categorySlug'), isFalse);
    });

    test('getBanners calls /api/banners/admin and retains inactive banners', () async {
      final requestedPaths = <String>[];
      final api = BhandarApiService(
        apiClient: ApiClient(
          baseUrl: 'https://api.example.com',
          authToken: 'admin-session',
          httpClient: MockClient((request) async {
            requestedPaths.add(request.url.path);
            return http.Response(
              jsonEncode({
                'success': true,
                'banners': [
                  {
                    '_id': '65f000000000000000000002',
                    'title': 'Paused Category Banner',
                    'imageUrl': 'https://media.example/cat.webp',
                    'type': 'CATEGORY',
                    'linkType': 'CATEGORY',
                    'linkValue': 'fungicides',
                    'displayOrder': 1,
                    'isActive': false,
                  }
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final banners = await api.getBanners();
      expect(requestedPaths, contains('/api/banners/admin'));
      expect(banners, hasLength(1));
      expect(banners.first.type, BannerType.category);
      expect(banners.first.isActive, isFalse);
      expect(banners.first.priority, 1);
    });
  });
}
