import '../core/network/api_client.dart';
import '../data/models/user_model.dart';
import '../models/category_model.dart';
import '../models/collection_model.dart';
import '../models/product_model.dart';
import '../models/banner_model.dart';
import '../models/blog_model.dart';
import '../models/coupon_model.dart';
import '../models/order_model.dart';
import '../models/dashboard_stats.dart';

class BhandarApiService {
  final ApiClient apiClient;

  BhandarApiService({required this.apiClient});

  Future<Map<String, dynamic>> getHomeLayout() async {
    final response = await apiClient.get('/api/storefront/home-sections/admin');
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  Future<Map<String, dynamic>> saveHomeLayout(
      Map<String, dynamic> layout) async {
    final response = await apiClient.put('/api/storefront/home-sections/admin',
        body: layout);
    return Map<String, dynamic>.from(response['data'] as Map);
  }

  void setAuthToken(String? token) {
    apiClient.authToken = token;
  }

  void updateBaseUrl(String newUrl, {String? token}) {
    apiClient.baseUrl = newUrl;
    apiClient.authToken = token;
  }

  // ==========================================
  // Authentication
  // ==========================================
  Future<UserModel> login(
      {required String identifier,
      required String password,
      bool rememberMe = true}) async {
    final response = await apiClient.post('/api/auth/login', body: {
      'email': identifier.trim().toLowerCase(),
      'password': password,
      'rememberMe': rememberMe,
    });

    if (response is! Map ||
        response['success'] != true ||
        response['user'] is! Map) {
      throw ApiException('Invalid administrator login response.');
    }
    final token = response['token'];
    if (token is! String || token.isEmpty) {
      throw ApiException(
          'The server did not return an administrator session token.');
    }
    final user = UserModel.fromJson(Map<String, dynamic>.from(response['user']),
        token: token);
    if (!user.isAdmin || user.id.isEmpty) {
      throw ApiException('This account cannot access the administrator panel.');
    }
    return user;
  }

  Future<UserModel> getAdminSession() async {
    final response = await apiClient.get('/api/auth/admin/me', useCache: false);
    if (response is! Map ||
        response['success'] != true ||
        response['user'] is! Map) {
      throw ApiException('Invalid administrator session response.');
    }
    final user = UserModel.fromJson(Map<String, dynamic>.from(response['user']),
        token: apiClient.authToken);
    if (!user.isAdmin || user.id.isEmpty) {
      throw ApiException('This account cannot access the administrator panel.');
    }
    return user;
  }

  Future<void> logoutAdmin() async {
    await apiClient.post('/api/auth/admin/logout');
  }

  Future<void> changeAdminPassword(
      {required String currentPassword, required String password}) async {
    await apiClient.post('/api/auth/admin/change-password', body: {
      'currentPassword': currentPassword,
      'password': password,
    });
  }

  Future<void> requestAdminPasswordReset({required String email}) async {
    await apiClient.post('/api/auth/admin/forgot-password',
        body: {'email': email.trim().toLowerCase()});
  }

  Future<void> resetAdminPassword(
      {required String email,
      required String token,
      required String password}) async {
    await apiClient.post('/api/auth/admin/reset-password', body: {
      'email': email.trim().toLowerCase(),
      'token': token.trim(),
      'password': password,
    });
  }

  // ==========================================
  // Categories
  // ==========================================
  Future<
      ({
        List<CategoryModel> categories,
        int total,
        int page,
        int limit,
        int pages
      })> getAdminCategoriesPage({
    int page = 1,
    int limit = 500,
    String? status,
    String? search,
    String? sort,
  }) async {
    final params = <String, String>{
      if (page > 1) 'page': '$page',
      'limit': '$limit',
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };
    final query = Uri(queryParameters: params).query;
    final response =
        await apiClient.get('/api/categories/admin?$query', useCache: false);
    if (response is List) {
      final items = response
          .map(
              (item) => CategoryModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      return (
        categories: items,
        total: items.length,
        page: 1,
        limit: limit,
        pages: 1
      );
    } else if (response is Map) {
      final list = response['categories'] ?? response['data'];
      if (list is List) {
        final items = list
            .map((item) =>
                CategoryModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        final total =
            int.tryParse((response['total'] ?? items.length).toString()) ??
                items.length;
        final currentPage =
            int.tryParse((response['page'] ?? page).toString()) ?? page;
        final pageLimit =
            int.tryParse((response['limit'] ?? limit).toString()) ?? limit;
        final totalPages =
            int.tryParse((response['pages'] ?? 1).toString()) ?? 1;
        return (
          categories: items,
          total: total,
          page: currentPage,
          limit: pageLimit,
          pages: totalPages < 1 ? 1 : totalPages,
        );
      }
    }
    throw ApiException('Invalid administrator category list response.');
  }

  Future<List<CategoryModel>> getCategories() async {
    final first = await getAdminCategoriesPage(limit: 500);
    if (first.pages <= 1) return first.categories;
    final all = <CategoryModel>[...first.categories];
    for (var p = 2; p <= first.pages; p++) {
      final next = await getAdminCategoriesPage(page: p, limit: 500);
      all.addAll(next.categories);
    }
    return all;
  }

  Future<CategoryModel> getAdminCategory(String id) async {
    final response =
        await apiClient.get('/api/categories/admin/$id', useCache: false);
    if (response is Map) {
      final data = response['category'] ?? response['data'];
      if (data is Map) {
        return CategoryModel.fromJson(Map<String, dynamic>.from(data));
      }
    }
    throw ApiException('Invalid administrator category response.');
  }

  Future<CategoryModel> createCategory(Map<String, dynamic> data) async {
    final response = await apiClient.post('/api/categories', body: data);
    if (response is Map) {
      final resData = response['category'] ?? response['data'] ?? response;
      return CategoryModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to create category');
  }

  Future<CategoryModel> updateCategory(
      String id, Map<String, dynamic> data) async {
    final response = await apiClient.put('/api/categories/$id', body: data);
    if (response is Map) {
      final resData = response['category'] ?? response['data'] ?? response;
      return CategoryModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to update category');
  }

  Future<void> deleteCategory(String id) async {
    await apiClient.delete('/api/categories/$id');
  }

  // ==========================================
  // Collections
  // ==========================================
  Future<
      ({
        List<CollectionModel> collections,
        int total,
        int page,
        int limit,
        int pages
      })> getAdminCollectionsPage({
    int page = 1,
    int limit = 500,
    String? status,
    String? search,
    String? sort,
  }) async {
    final params = <String, String>{
      if (page > 1) 'page': '$page',
      'limit': '$limit',
      if (status != null && status.isNotEmpty) 'status': status,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };
    final query = Uri(queryParameters: params).query;
    final response =
        await apiClient.get('/api/collections/admin?$query', useCache: false);
    if (response is List) {
      final items = response
          .map((item) =>
              CollectionModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      return (
        collections: items,
        total: items.length,
        page: 1,
        limit: limit,
        pages: 1
      );
    } else if (response is Map) {
      final list = response['collections'] ?? response['data'];
      if (list is List) {
        final items = list
            .map((item) =>
                CollectionModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
        final total =
            int.tryParse((response['total'] ?? items.length).toString()) ??
                items.length;
        final currentPage =
            int.tryParse((response['page'] ?? page).toString()) ?? page;
        final pageLimit =
            int.tryParse((response['limit'] ?? limit).toString()) ?? limit;
        final totalPages =
            int.tryParse((response['pages'] ?? 1).toString()) ?? 1;
        return (
          collections: items,
          total: total,
          page: currentPage,
          limit: pageLimit,
          pages: totalPages < 1 ? 1 : totalPages,
        );
      }
    }
    throw ApiException('Invalid administrator collection list response.');
  }

  Future<List<CollectionModel>> getCollections() async {
    final first = await getAdminCollectionsPage(limit: 500);
    if (first.pages <= 1) return first.collections;
    final all = <CollectionModel>[...first.collections];
    for (var p = 2; p <= first.pages; p++) {
      final next = await getAdminCollectionsPage(page: p, limit: 500);
      all.addAll(next.collections);
    }
    return all;
  }

  Future<CollectionModel> getAdminCollection(String id) async {
    final response =
        await apiClient.get('/api/collections/admin/$id', useCache: false);
    if (response is Map) {
      final data = response['collection'] ?? response['data'];
      if (data is Map) {
        return CollectionModel.fromJson(Map<String, dynamic>.from(data));
      }
    }
    throw ApiException('Invalid administrator collection response.');
  }

  Future<CollectionModel> createCollection(Map<String, dynamic> data) async {
    final response = await apiClient.post('/api/collections', body: data);
    if (response is Map) {
      final resData = response['collection'] ?? response['data'] ?? response;
      return CollectionModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to create collection');
  }

  Future<CollectionModel> updateCollection(
      String id, Map<String, dynamic> data) async {
    final response = await apiClient.put('/api/collections/$id', body: data);
    if (response is Map) {
      final resData = response['collection'] ?? response['data'] ?? response;
      return CollectionModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to update collection');
  }

  Future<void> deleteCollection(String id) async {
    await apiClient.delete('/api/collections/$id');
  }

  Future<void> setCollectionProducts(
      String collectionId, List<String> productIds) async {
    await apiClient.put(
      '/api/collections/${Uri.encodeComponent(collectionId)}/products',
      body: {'productIds': productIds},
    );
  }

  // ==========================================
  // Products
  // ==========================================
  Future<
      ({
        List<ProductModel> products,
        int total,
        int page,
        int limit,
        int pages,
      })> getAdminProductsPage({
    int page = 1,
    int limit = 25,
    String? categoryId,
    String? collectionId,
    String? status,
    String? availability,
    bool? featured,
    bool includeDeleted = false,
    String? search,
    String sort = 'newest',
  }) async {
    final safePage = page < 1 ? 1 : page;
    final safeLimit = limit.clamp(1, 500);
    final queryParams = <String, String>{
      'page': '$safePage',
      'limit': '$safeLimit',
      if (sort.isNotEmpty) 'sort': sort,
      if (includeDeleted) 'includeDeleted': 'true',
      if (featured != null) 'featured': featured ? 'true' : 'false',
      if (status != null && status.isNotEmpty && status != 'ALL')
        'status': status,
      if (availability != null && availability.isNotEmpty)
        'availability': availability,
      if (categoryId != null &&
          RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(categoryId))
        'categoryId': categoryId,
      if (collectionId != null &&
          RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(collectionId))
        'collectionId': collectionId,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final query = Uri(queryParameters: queryParams).query;
    final response =
        await apiClient.get('/api/products/admin?$query', useCache: false);
    if (response is List) {
      final list = response
          .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
      return (
        products: list,
        total: list.length,
        page: safePage,
        limit: safeLimit,
        pages: 1,
      );
    } else if (response is Map) {
      final rawList = response['products'] ?? response['data'];
      final products = rawList is List
          ? rawList
              .whereType<Map>()
              .map((item) =>
                  ProductModel.fromJson(Map<String, dynamic>.from(item)))
              .toList()
          : <ProductModel>[];
      final total = (response['total'] is num)
          ? (response['total'] as num).toInt()
          : products.length;
      final resPage = (response['page'] is num)
          ? (response['page'] as num).toInt()
          : safePage;
      final resLimit = (response['limit'] is num)
          ? (response['limit'] as num).toInt()
          : safeLimit;
      final resPages = (response['pages'] is num)
          ? (response['pages'] as num).toInt()
          : (total / resLimit).ceil().clamp(1, 999999);
      return (
        products: products,
        total: total,
        page: resPage,
        limit: resLimit,
        pages: resPages < 1 ? 1 : resPages,
      );
    }
    throw ApiException('Invalid administrator product list response.');
  }

  Future<List<ProductModel>> getProducts(
      {String? category, String? search}) async {
    final result = await getAdminProductsPage(
      page: 1,
      limit: 500,
      categoryId:
          category != null && RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(category)
              ? category
              : null,
      search: search,
    );
    return result.products;
  }

  Future<ProductModel> getAdminProductById(String id) async {
    final response = await apiClient.get(
      '/api/products/admin/${Uri.encodeComponent(id)}',
      useCache: false,
    );
    if (response is Map) {
      final resData = response['product'] ?? response['data'];
      if (resData is Map) {
        return ProductModel.fromJson(Map<String, dynamic>.from(resData));
      }
    }
    throw ApiException('Invalid administrator product response.');
  }

  Future<({String revision, List<ProductModel> products})>
      getFeaturedLayout() async {
    final response = await apiClient.get('/api/products/admin/featured-layout',
        useCache: false);
    return (
      revision: response['revision'] as String,
      products: (response['products'] as List)
          .map((item) => ProductModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  Future<void> saveFeaturedLayout(String revision, List<String> ids) async {
    await apiClient.put('/api/products/admin/featured-layout',
        body: {'revision': revision, 'ids': ids});
  }

  Future<ProductModel> createProduct(Map<String, dynamic> data) async {
    final response = await apiClient.post('/api/products', body: data);
    if (response is Map) {
      final resData = response['product'] ?? response['data'] ?? response;
      return ProductModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to create product');
  }

  Future<ProductModel> updateProduct(
      String id, Map<String, dynamic> data) async {
    final response = await apiClient.put('/api/products/$id', body: data);
    if (response is Map) {
      final resData = response['product'] ?? response['data'] ?? response;
      return ProductModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to update product');
  }

  Future<void> deleteProduct(String id) async {
    await apiClient.delete('/api/products/${Uri.encodeComponent(id)}');
  }

  Future<ProductModel> restoreProduct(String id) async {
    final response = await apiClient.patch(
      '/api/products/admin/${Uri.encodeComponent(id)}/restore',
      body: {},
    );
    if (response is Map) {
      final resData = response['product'] ?? response['data'];
      if (resData is Map) {
        return ProductModel.fromJson(Map<String, dynamic>.from(resData));
      }
    }
    throw ApiException('Failed to restore product');
  }

  Future<Map<String, dynamic>> adjustVariantStock({
    required String productId,
    required String variantId,
    required String adjustmentId,
    required int delta,
    required String reason,
  }) async {
    final response = await apiClient.post(
      '/api/products/admin/$productId/variants/$variantId/stock-adjustments',
      body: {'adjustmentId': adjustmentId, 'delta': delta, 'reason': reason},
    );
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ApiException('Failed to adjust inventory');
  }

  Future<List<Map<String, dynamic>>> getVariantStockHistory({
    required String productId,
    required String variantId,
    int page = 1,
    int limit = 50,
  }) async {
    final response = await apiClient.get(
      '/api/products/admin/$productId/variants/$variantId/stock-adjustments?page=$page&limit=${limit.clamp(1, 100)}',
      useCache: false,
    );
    if (response is Map && response['adjustments'] is List) {
      return (response['adjustments'] as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    throw ApiException('Invalid inventory history response.');
  }

  // ==========================================
  // Admin blogs
  // ==========================================
  Future<({List<BlogModel> blogs, int total, int pages})> getAdminBlogs(
      {int page = 1, int size = 10, String search = '', String? status}) async {
    final query = Uri(queryParameters: {
      'page': '$page',
      'size': '$size',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.isNotEmpty) 'status': status
    }).query;
    final response =
        await apiClient.get('/api/blogs/admin?$query', useCache: false);
    if (response is! Map ||
        response['blogs'] is! List ||
        response['total'] is! int ||
        response['pages'] is! int) {
      throw ApiException('Invalid Admin blog list response.');
    }
    return (
      blogs: (response['blogs'] as List)
          .map((item) =>
              BlogModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      total: response['total'] as int,
      pages: response['pages'] as int
    );
  }

  Future<BlogModel> getAdminBlog(String id) async {
    final response = await apiClient
        .get('/api/blogs/admin/${Uri.encodeComponent(id)}', useCache: false);
    if (response is Map && response['blog'] is Map) {
      return BlogModel.fromJson(
          Map<String, dynamic>.from(response['blog'] as Map));
    }
    throw ApiException('Invalid Admin blog response.');
  }

  Future<BlogModel> createBlog(Map<String, dynamic> body) async {
    final response = await apiClient.post('/api/blogs', body: body);
    if (response is Map && response['blog'] is Map) {
      return BlogModel.fromJson(
          Map<String, dynamic>.from(response['blog'] as Map));
    }
    throw ApiException('Could not create blog.');
  }

  Future<BlogModel> updateBlog(String id, Map<String, dynamic> body) async {
    final response = await apiClient
        .put('/api/blogs/${Uri.encodeComponent(id)}', body: body);
    if (response is Map && response['blog'] is Map) {
      return BlogModel.fromJson(
          Map<String, dynamic>.from(response['blog'] as Map));
    }
    throw ApiException('Could not update blog.');
  }

  Future<void> setBlogPublication(String id, Map<String, dynamic> body) async {
    await apiClient.patch('/api/blogs/${Uri.encodeComponent(id)}/publish',
        body: body);
  }

  Future<void> deleteBlog(String id, int version) async {
    await apiClient.delete('/api/blogs/${Uri.encodeComponent(id)}',
        body: {'version': version});
  }

  // ==========================================
  // Banners
  // ==========================================
  Future<List<BannerModel>> getBanners() async {
    final response = await apiClient.get('/api/banners/admin', useCache: false);
    if (response is List) {
      return response
          .map((item) => BannerModel.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } else if (response is Map) {
      final list = response['banners'] ?? response['data'];
      if (list is List) {
        return list
            .map(
                (item) => BannerModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      }
    }
    return [];
  }

  Future<BannerModel> createBanner(Map<String, dynamic> data) async {
    final response = await apiClient.post('/api/banners', body: data);
    if (response is Map) {
      final resData = response['banner'] ?? response['data'] ?? response;
      return BannerModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to create banner');
  }

  Future<BannerModel> updateBanner(String id, Map<String, dynamic> data) async {
    final response = await apiClient.put('/api/banners/$id', body: data);
    if (response is Map) {
      final resData = response['banner'] ?? response['data'] ?? response;
      return BannerModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to update banner');
  }

  Future<void> deleteBanner(String id) async {
    await apiClient.delete('/api/banners/$id');
  }

  // ==========================================
  // Coupons
  // ==========================================
  Future<
      ({
        List<CouponModel> coupons,
        int pages,
        int total,
        CouponSummary? summary
      })> getCoupons({
    int page = 1,
    String search = '',
    String? status,
  }) async {
    final query = Uri(queryParameters: {
      'page': '$page',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null && status.isNotEmpty) 'status': status,
    }).query;
    final response =
        await apiClient.get('/api/coupons/admin/list?$query', useCache: false);
    if (response is! Map ||
        response['data'] is! List ||
        response['pages'] is! int ||
        response['total'] is! int) {
      throw ApiException('Invalid coupon list response.');
    }
    return (
      coupons: (response['data'] as List)
          .map((row) => CouponModel.fromJson(Map<String, dynamic>.from(row)))
          .toList(),
      pages: response['pages'] as int,
      total: response['total'] as int,
      summary: response['summary'] is Map
          ? CouponSummary.fromJson(
              Map<String, dynamic>.from(response['summary'] as Map))
          : null,
    );
  }

  Future<CouponModel> createCoupon(Map<String, dynamic> data) async {
    final response = await apiClient.post('/api/coupons', body: data);
    if (response is Map) {
      final resData = response['coupon'] ?? response['data'] ?? response;
      return CouponModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to create coupon');
  }

  Future<CouponModel> updateCoupon(String id, Map<String, dynamic> data) async {
    final response = await apiClient
        .put('/api/coupons/${Uri.encodeComponent(id)}', body: data);
    if (response is Map) {
      final resData = response['coupon'] ?? response['data'] ?? response;
      return CouponModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Failed to update coupon');
  }

  Future<void> deleteCoupon(String id) async {
    await apiClient.delete('/api/coupons/${Uri.encodeComponent(id)}');
  }

  // ==========================================
  // Orders
  // ==========================================
  static const _allowedOrderFilters = {
    'paymentStatus',
    'paymentMethod',
    'fulfillmentStatus',
    'from',
    'to',
  };

  Future<
      ({
        List<OrderModel> orders,
        int total,
        int pages,
        OrderSummary? summary
      })> getOrders({
    int page = 1,
    int limit = 20,
    String search = '',
    OrderStatus? status,
    Map<String, String> filters = const {},
  }) async {
    final sanitizedFilters = <String, String>{
      for (final entry in filters.entries)
        if (_allowedOrderFilters.contains(entry.key) &&
            entry.value.trim().isNotEmpty)
          entry.key: entry.value.trim(),
    };
    final query = Uri(queryParameters: {
      ...sanitizedFilters,
      'page': '$page',
      'limit': '$limit',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null) 'overallStatus': status.apiValue.toUpperCase(),
    }).query;
    final response = await apiClient.get('/api/orders?$query', useCache: false);
    if (response is! Map ||
        response['data'] is! List ||
        response['total'] is! int ||
        response['pages'] is! int) {
      throw ApiException('Invalid order list response.');
    }
    final summaryRaw = response['summary'];
    final summary = summaryRaw is Map
        ? OrderSummary.fromJson(Map<String, dynamic>.from(summaryRaw))
        : null;
    return (
      orders: (response['data'] as List)
          .map((item) => OrderModel.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      total: response['total'] as int,
      pages: response['pages'] as int,
      summary: summary,
    );
  }

  Future<List<OrderModel>> exportOrders({
    String search = '',
    OrderStatus? status,
    Map<String, String> filters = const {},
  }) async {
    final allOrders = <OrderModel>[];
    var page = 1;
    var totalPages = 1;
    do {
      final res = await getOrders(
        page: page,
        limit: 500,
        search: search,
        status: status,
        filters: filters,
      );
      allOrders.addAll(res.orders);
      totalPages = res.pages;
      page++;
    } while (page <= totalPages && page <= 100);
    return allOrders;
  }

  Future<OrderModel> getOrder(String id) async => _parseOrder(
        await apiClient.get('/api/orders/${Uri.encodeComponent(id)}',
            useCache: false),
      );

  Future<OrderModel> performOrderAction(
      String id, String operation, Map<String, dynamic> body) async {
    const operations = {'fulfillments', 'notes'};
    if (!operations.contains(operation)) {
      throw ArgumentError.value(operation, 'operation');
    }
    final endpoint = '/api/orders/${Uri.encodeComponent(id)}/$operation';
    return _parseOrder(operation == 'notes'
        ? await apiClient.patch(endpoint, body: body)
        : await apiClient.post(endpoint, body: body));
  }

  OrderModel _parseOrder(dynamic response) {
    if (response is Map) {
      final resData = response['order'] ?? response['data'] ?? response;
      return OrderModel.fromJson(Map<String, dynamic>.from(resData));
    }
    throw ApiException('Invalid order response.');
  }

  // ==========================================
  // Customer directory
  Future<
      ({
        List<Map<String, dynamic>> rows,
        int pages,
        int total,
        Map<String, dynamic> summary
      })> getCustomerPage(
    String path, {
    required int page,
    int? limit,
    String search = '',
    String? accountStatus,
    bool? isPhoneVerified,
  }) async {
    final query = Uri(queryParameters: {
      'page': '$page',
      if (limit != null) 'limit': '$limit',
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (accountStatus != null && accountStatus.trim().isNotEmpty)
        'accountStatus': accountStatus.trim().toUpperCase(),
      if (isPhoneVerified != null)
        'isPhoneVerified': isPhoneVerified.toString(),
    }).query;
    final response = await apiClient.get('$path?$query', useCache: false);
    if (response is! Map ||
        response['data'] is! List ||
        response['pages'] is! int ||
        response['total'] is! int) {
      throw ApiException('Invalid customer page response.');
    }
    return (
      rows: (response['data'] as List)
          .map((row) => Map<String, dynamic>.from(row))
          .toList(),
      pages: response['pages'] as int,
      total: response['total'] as int,
      summary: response['summary'] is Map
          ? Map<String, dynamic>.from(response['summary'] as Map)
          : const <String, dynamic>{},
    );
  }

  Future<Map<String, dynamic>> getCustomer(String id) async {
    final response = await apiClient.get(
      '/api/customers/${Uri.encodeComponent(id)}',
      useCache: false,
    );
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data']);
    }
    throw ApiException('Invalid customer profile response.');
  }

  Future<Map<String, dynamic>> updateCustomer(
      String id, Map<String, dynamic> body) async {
    final response = await apiClient.put(
      '/api/customers/${Uri.encodeComponent(id)}',
      body: body,
    );
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data']);
    }
    throw ApiException('Invalid customer update response.');
  }

  Future<Map<String, dynamic>> updateCustomerStatus(
      String id, String accountStatus) async {
    final response = await apiClient.patch(
      '/api/customers/${Uri.encodeComponent(id)}/status',
      body: {'accountStatus': accountStatus.toUpperCase()},
    );
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data']);
    }
    throw ApiException('Invalid customer status response.');
  }

  Future<void> permanentlyDeleteCustomer(String id) async {
    await apiClient.delete('/api/customers/${Uri.encodeComponent(id)}',
        body: {'confirmation': 'DELETE'});
  }

  Future<Map<String, dynamic>> updateCustomerNote(
      String id, String note) async {
    final response = await apiClient.patch(
      '/api/customers/${Uri.encodeComponent(id)}/note',
      body: {'note': note},
    );
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data']);
    }
    throw ApiException('Invalid customer note response.');
  }

  Future<Map<String, dynamic>> addCustomerAddress(
      String id, Map<String, dynamic> body) async {
    final response = await apiClient.post(
      '/api/customers/${Uri.encodeComponent(id)}/addresses',
      body: body,
    );
    if (response is Map && response['customer'] is Map) {
      return Map<String, dynamic>.from(response['customer']);
    }
    throw ApiException('Invalid address create response.');
  }

  Future<Map<String, dynamic>> updateCustomerAddress(
    String id,
    String addressId,
    Map<String, dynamic> body,
  ) async {
    final response = await apiClient.patch(
      '/api/customers/${Uri.encodeComponent(id)}/addresses/${Uri.encodeComponent(addressId)}',
      body: body,
    );
    if (response is Map && response['customer'] is Map) {
      return Map<String, dynamic>.from(response['customer']);
    }
    throw ApiException('Invalid address update response.');
  }

  Future<Map<String, dynamic>> deleteCustomerAddress(
      String id, String addressId) async {
    final response = await apiClient.delete(
      '/api/customers/${Uri.encodeComponent(id)}/addresses/${Uri.encodeComponent(addressId)}',
    );
    if (response is Map && response['customer'] is Map) {
      return Map<String, dynamic>.from(response['customer']);
    }
    throw ApiException('Invalid address delete response.');
  }

  // Dashboard Stats
  // ==========================================
  Future<DashboardStats> getDashboardStats(
      {Map<String, String> filters = const {}}) async {
    final query = Uri(queryParameters: filters.isEmpty ? null : filters).query;
    final response = await apiClient.get(
        '/api/dashboard/stats${query.isEmpty ? '' : '?$query'}',
        useCache: false);
    if (response is Map) {
      final dashboard = response['data'];
      if (dashboard is Map && dashboard['summary'] is Map) {
        return DashboardStats.fromJson({
          ...Map<String, dynamic>.from(dashboard),
          ...Map<String, dynamic>.from(dashboard['summary']),
          'revenueTrend': dashboard['revenueTrend'],
          'recentOrders': dashboard['recentOrders'],
          'lowStockVariants': dashboard['lowStockVariants'],
          'attentionOrders': dashboard['attentionOrders'],
          'generatedAt': dashboard['generatedAt'],
        });
      }
    }
    throw ApiException('Failed to load dashboard statistics');
  }

  // ==========================================
  // Image Uploads (Google Cloud Storage Bucket)
  // ==========================================
  Future<BannerImageUpload> uploadBannerImage({
    required List<int> bytes,
    required String filename,
    required String placement,
  }) async {
    return apiClient.uploadBannerBytes(
      bytes: bytes,
      filename: filename,
      placement: placement,
    );
  }

  Future<String> uploadImage({
    required List<int> bytes,
    required String filename,
    String folder = 'categories',
  }) async {
    return apiClient.uploadImageBytes(
      bytes: bytes,
      filename: filename,
      folder: folder,
    );
  }

  Future<Map<String, dynamic>> getPricingPolicy() async {
    final response =
        await apiClient.get('/api/admin/pricing-policy', useCache: false);
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    throw ApiException('Invalid pricing policy response.');
  }

  Future<Map<String, dynamic>> updatePricingPolicy(
      Map<String, dynamic> body) async {
    final response =
        await apiClient.put('/api/admin/pricing-policy', body: body);
    if (response is Map) {
      return Map<String, dynamic>.from(response);
    }
    throw ApiException('Invalid pricing policy update response.');
  }

  Future<Map<String, dynamic>> getOrderCasesAndLedger(String orderId) async {
    final response = await apiClient.get(
        '/api/orders/${Uri.encodeComponent(orderId)}/cases',
        useCache: false);
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid offline cases response.');
  }

  Future<Map<String, dynamic>> getOrderShipments(String orderId) async {
    final response = await apiClient.get(
        '/api/orders/${Uri.encodeComponent(orderId)}/shipments',
        useCache: false);
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid shipment operations response.');
  }

  Future<Map<String, dynamic>> postOrderSubResource(
      String orderId, String path, Map<String, dynamic> body) async {
    final response = await apiClient
        .post('/api/orders/${Uri.encodeComponent(orderId)}/$path', body: body);
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ApiException('Invalid order action response.');
  }

  Future<Map<String, dynamic>> patchOrderSubResource(
      String orderId, String path, Map<String, dynamic> body) async {
    final response = await apiClient
        .patch('/api/orders/${Uri.encodeComponent(orderId)}/$path', body: body);
    if (response is Map) return Map<String, dynamic>.from(response);
    throw ApiException('Invalid order update response.');
  }

  Future<List<Map<String, dynamic>>> getStorefrontRevisions() async {
    final response =
        await apiClient.get('/api/admin/storefront', useCache: false);
    if (response is Map && response['data'] is List) {
      return (response['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    throw ApiException('Invalid storefront revisions response.');
  }

  Future<Map<String, dynamic>> getStorefrontRevision(String id) async {
    final response = await apiClient.get(
        '/api/admin/storefront/${Uri.encodeComponent(id)}',
        useCache: false);
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid storefront revision response.');
  }

  Future<Map<String, dynamic>> createStorefrontDraft(
      Map<String, dynamic> body) async {
    final response = await apiClient.post('/api/admin/storefront', body: body);
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid storefront draft response.');
  }

  Future<Map<String, dynamic>> seedSupportPolicyDefaults() async {
    final response =
        await apiClient.post('/api/admin/storefront/seed-defaults', body: {});
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid seed defaults response.');
  }

  Future<Map<String, dynamic>> updateStorefrontDraft(
      String id, Map<String, dynamic> body) async {
    final response = await apiClient
        .patch('/api/admin/storefront/${Uri.encodeComponent(id)}', body: body);
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid storefront draft update response.');
  }

  Future<Map<String, dynamic>> publishStorefrontRevision(
      String id, int version) async {
    final response = await apiClient.post(
        '/api/admin/storefront/${Uri.encodeComponent(id)}/publish',
        body: {'version': version});
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid storefront publish response.');
  }

  Future<Map<String, dynamic>> unpublishStorefrontRevision(
      String id, int version) async {
    final response = await apiClient.post(
        '/api/admin/storefront/${Uri.encodeComponent(id)}/unpublish',
        body: {'version': version});
    if (response is Map && response['data'] is Map) {
      return Map<String, dynamic>.from(response['data'] as Map);
    }
    throw ApiException('Invalid storefront unpublish response.');
  }
}
