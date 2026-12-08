import '../../services/bhandar_api_service.dart';
import '../models/user_model.dart';
import '../../models/category_model.dart';
import '../../models/collection_model.dart';
import '../../models/product_model.dart';
import '../../models/banner_model.dart';
import '../../models/blog_model.dart';
import '../../models/coupon_model.dart';
import '../../models/order_model.dart';
import '../../models/dashboard_stats.dart';

class BhandarRepository {
  final BhandarApiService apiService;

  BhandarRepository({required this.apiService});

  Future<Map<String, dynamic>> getHomeLayout() => apiService.getHomeLayout();

  Future<Map<String, dynamic>> saveHomeLayout(Map<String, dynamic> layout) =>
      apiService.saveHomeLayout(layout);

  Future<
      ({
        List<Map<String, dynamic>> rows,
        int pages,
        int total,
        Map<String, dynamic> summary
      })> getCustomers(
    int page,
    String search, {
    int? limit,
    String? accountStatus,
    bool? isPhoneVerified,
  }) =>
      apiService.getCustomerPage(
        '/api/customers',
        page: page,
        limit: limit,
        search: search,
        accountStatus: accountStatus,
        isPhoneVerified: isPhoneVerified,
      );

  Future<Map<String, dynamic>> getCustomer(String id) =>
      apiService.getCustomer(id);

  Future<
      ({
        List<Map<String, dynamic>> rows,
        int pages,
        int total,
        Map<String, dynamic> summary
      })> getCustomerOrders(
    String id,
    int page, {
    int? limit,
  }) =>
      apiService.getCustomerPage(
        '/api/customers/${Uri.encodeComponent(id)}/orders',
        page: page,
        limit: limit,
      );

  Future<Map<String, dynamic>> updateCustomer(
          String id, Map<String, dynamic> body) =>
      apiService.updateCustomer(id, body);

  Future<Map<String, dynamic>> updateCustomerStatus(
          String id, String accountStatus) =>
      apiService.updateCustomerStatus(id, accountStatus);

  Future<void> permanentlyDeleteCustomer(String id) =>
      apiService.permanentlyDeleteCustomer(id);

  Future<Map<String, dynamic>> updateCustomerNote(String id, String note) =>
      apiService.updateCustomerNote(id, note);

  Future<Map<String, dynamic>> addCustomerAddress(
          String id, Map<String, dynamic> body) =>
      apiService.addCustomerAddress(id, body);

  Future<Map<String, dynamic>> updateCustomerAddress(
    String id,
    String addressId,
    Map<String, dynamic> body,
  ) =>
      apiService.updateCustomerAddress(id, addressId, body);

  Future<Map<String, dynamic>> deleteCustomerAddress(
          String id, String addressId) =>
      apiService.deleteCustomerAddress(id, addressId);

  Future<UserModel> login(
      {required String identifier,
      required String password,
      bool rememberMe = true}) async {
    final user = await apiService.login(
        identifier: identifier, password: password, rememberMe: rememberMe);
    apiService.setAuthToken(user.token);
    return user;
  }

  Future<UserModel> getAdminSession() => apiService.getAdminSession();

  Future<void> logoutAdmin() => apiService.logoutAdmin();

  Future<void> changeAdminPassword(
          {required String currentPassword, required String password}) =>
      apiService.changeAdminPassword(
          currentPassword: currentPassword, password: password);

  Future<void> requestAdminPasswordReset({required String email}) =>
      apiService.requestAdminPasswordReset(email: email);

  Future<void> resetAdminPassword(
          {required String email,
          required String token,
          required String password}) =>
      apiService.resetAdminPassword(
          email: email, token: token, password: password);

  void logout() {
    apiService.setAuthToken(null);
  }

  void setAuthToken(String? token) {
    apiService.setAuthToken(token);
  }

  String get apiBaseUrl => apiService.apiClient.baseUrl;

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
  }) =>
      apiService.getAdminCategoriesPage(
        page: page,
        limit: limit,
        status: status,
        search: search,
        sort: sort,
      );
  Future<List<CategoryModel>> getCategories() => apiService.getCategories();
  Future<CategoryModel> getAdminCategory(String id) =>
      apiService.getAdminCategory(id);
  Future<CategoryModel> addCategory(Map<String, dynamic> data) =>
      apiService.createCategory(data);
  Future<CategoryModel> updateCategory(String id, Map<String, dynamic> data) =>
      apiService.updateCategory(id, data);
  Future<void> deleteCategory(String id) => apiService.deleteCategory(id);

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
  }) =>
      apiService.getAdminCollectionsPage(
        page: page,
        limit: limit,
        status: status,
        search: search,
        sort: sort,
      );
  Future<List<CollectionModel>> getCollections() => apiService.getCollections();
  Future<CollectionModel> getAdminCollection(String id) =>
      apiService.getAdminCollection(id);
  Future<CollectionModel> addCollection(Map<String, dynamic> data) =>
      apiService.createCollection(data);
  Future<CollectionModel> updateCollection(
          String id, Map<String, dynamic> data) =>
      apiService.updateCollection(id, data);
  Future<void> deleteCollection(String id) => apiService.deleteCollection(id);
  Future<void> setCollectionProducts(
          String collectionId, List<String> productIds) =>
      apiService.setCollectionProducts(collectionId, productIds);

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
  }) =>
      apiService.getAdminProductsPage(
        page: page,
        limit: limit,
        categoryId: categoryId,
        collectionId: collectionId,
        status: status,
        availability: availability,
        featured: featured,
        includeDeleted: includeDeleted,
        search: search,
        sort: sort,
      );

  Future<ProductModel> getAdminProductById(String id) =>
      apiService.getAdminProductById(id);

  Future<List<ProductModel>> getProducts({String? category, String? search}) =>
      apiService.getProducts(category: category, search: search);
  Future<({String revision, List<ProductModel> products})>
      getFeaturedLayout() => apiService.getFeaturedLayout();
  Future<void> saveFeaturedLayout(String revision, List<String> ids) =>
      apiService.saveFeaturedLayout(revision, ids);
  Future<ProductModel> addProduct(Map<String, dynamic> data) =>
      apiService.createProduct(data);
  Future<ProductModel> updateProduct(String id, Map<String, dynamic> data) =>
      apiService.updateProduct(id, data);
  Future<void> deleteProduct(String id) => apiService.deleteProduct(id);
  Future<ProductModel> restoreProduct(String id) =>
      apiService.restoreProduct(id);
  Future<Map<String, dynamic>> adjustVariantStock({
    required String productId,
    required String variantId,
    required String adjustmentId,
    required int delta,
    required String reason,
  }) =>
      apiService.adjustVariantStock(
        productId: productId,
        variantId: variantId,
        adjustmentId: adjustmentId,
        delta: delta,
        reason: reason,
      );
  Future<List<Map<String, dynamic>>> getVariantStockHistory({
    required String productId,
    required String variantId,
    int page = 1,
    int limit = 50,
  }) =>
      apiService.getVariantStockHistory(
        productId: productId,
        variantId: variantId,
        page: page,
        limit: limit,
      );

  Future<({List<BlogModel> blogs, int total, int pages})> getAdminBlogs(
          {int page = 1, int size = 10, String search = '', String? status}) =>
      apiService.getAdminBlogs(
          page: page, size: size, search: search, status: status);
  Future<BlogModel> getAdminBlog(String id) => apiService.getAdminBlog(id);
  Future<BlogModel> createBlog(Map<String, dynamic> body) =>
      apiService.createBlog(body);
  Future<BlogModel> updateBlog(String id, Map<String, dynamic> body) =>
      apiService.updateBlog(id, body);
  Future<void> setBlogPublication(String id, Map<String, dynamic> body) =>
      apiService.setBlogPublication(id, body);
  Future<void> deleteBlog(String id, int version) =>
      apiService.deleteBlog(id, version);
  Future<List<BannerModel>> getBanners() => apiService.getBanners();
  Future<BannerModel> addBanner(Map<String, dynamic> data) =>
      apiService.createBanner(data);
  Future<BannerModel> updateBanner(String id, Map<String, dynamic> data) =>
      apiService.updateBanner(id, data);
  Future<void> deleteBanner(String id) => apiService.deleteBanner(id);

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
  }) =>
      apiService.getCoupons(page: page, search: search, status: status);

  Future<CouponModel> createCoupon(Map<String, dynamic> data) =>
      apiService.createCoupon(data);
  Future<CouponModel> addCoupon(Map<String, dynamic> data) =>
      apiService.createCoupon(data);
  Future<CouponModel> updateCoupon(String id, Map<String, dynamic> data) =>
      apiService.updateCoupon(id, data);
  Future<void> deleteCoupon(String id) => apiService.deleteCoupon(id);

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
  }) =>
      apiService.getOrders(
          page: page,
          limit: limit,
          search: search,
          status: status,
          filters: filters);

  Future<List<OrderModel>> exportOrders({
    String search = '',
    OrderStatus? status,
    Map<String, String> filters = const {},
  }) =>
      apiService.exportOrders(search: search, status: status, filters: filters);

  Future<OrderModel> getOrder(String id) => apiService.getOrder(id);
  Future<OrderModel> performOrderAction(
          String id, String operation, Map<String, dynamic> body) =>
      apiService.performOrderAction(id, operation, body);

  Future<Map<String, dynamic>> getPricingPolicy() =>
      apiService.getPricingPolicy();

  Future<Map<String, dynamic>> updatePricingPolicy(Map<String, dynamic> body) =>
      apiService.updatePricingPolicy(body);

  Future<Map<String, dynamic>> getOrderCasesAndLedger(String orderId) =>
      apiService.getOrderCasesAndLedger(orderId);

  Future<Map<String, dynamic>> createOfflineCase(
          String orderId, Map<String, dynamic> body) =>
      apiService.postOrderSubResource(orderId, 'cases', body);

  Future<Map<String, dynamic>> transitionOfflineCase(
          String orderId, String caseId, Map<String, dynamic> body) =>
      apiService.postOrderSubResource(
          orderId, 'cases/${Uri.encodeComponent(caseId)}/transition', body);

  Future<Map<String, dynamic>> updateCaseKycChecklist(
          String orderId, String caseId, Map<String, dynamic> body) =>
      apiService.patchOrderSubResource(
          orderId, 'cases/${Uri.encodeComponent(caseId)}/kyc', body);

  Future<Map<String, dynamic>> recordOfflineCollection(
          String orderId, Map<String, dynamic> body) =>
      apiService.postOrderSubResource(orderId, 'offline-collections', body);

  Future<Map<String, dynamic>> approveManualRefund(
          String orderId, Map<String, dynamic> body) =>
      apiService.postOrderSubResource(orderId, 'manual-refunds', body);

  Future<Map<String, dynamic>> updateManualRefundTransfer(
          String orderId, String refundLedgerId, Map<String, dynamic> body) =>
      apiService.patchOrderSubResource(orderId,
          'manual-refunds/${Uri.encodeComponent(refundLedgerId)}', body);

  Future<Map<String, dynamic>> getOrderShipments(String orderId) =>
      apiService.getOrderShipments(orderId);

  Future<Map<String, dynamic>> bookShipment(
          String orderId, Map<String, dynamic> body) =>
      apiService.postOrderSubResource(orderId, 'shipments/book', body);

  Future<Map<String, dynamic>> reconcileShipment(
          String orderId, String operationId) =>
      apiService.postOrderSubResource(orderId,
          'shipments/${Uri.encodeComponent(operationId)}/reconcile', {});

  Future<Map<String, dynamic>> generateShipmentLabel(
          String orderId, String operationId) =>
      apiService.postOrderSubResource(
          orderId, 'shipments/${Uri.encodeComponent(operationId)}/label', {});

  Future<Map<String, dynamic>> scheduleShipmentPickup(
          String orderId, String operationId, Map<String, dynamic> body) =>
      apiService.postOrderSubResource(orderId,
          'shipments/${Uri.encodeComponent(operationId)}/pickup', body);

  Future<Map<String, dynamic>> syncShipmentTracking(
          String orderId, String operationId) =>
      apiService.postOrderSubResource(orderId,
          'shipments/${Uri.encodeComponent(operationId)}/tracking-sync', {});

  Future<Map<String, dynamic>> recordDeliveryException(
          String orderId, String operationId, Map<String, dynamic> body) =>
      apiService.postOrderSubResource(orderId,
          'shipments/${Uri.encodeComponent(operationId)}/exception', body);

  Future<List<Map<String, dynamic>>> getStorefrontRevisions() =>
      apiService.getStorefrontRevisions();

  Future<Map<String, dynamic>> getStorefrontRevision(String id) =>
      apiService.getStorefrontRevision(id);

  Future<Map<String, dynamic>> createStorefrontDraft(
          Map<String, dynamic> body) =>
      apiService.createStorefrontDraft(body);

  Future<Map<String, dynamic>> seedSupportPolicyDefaults() =>
      apiService.seedSupportPolicyDefaults();

  Future<Map<String, dynamic>> updateStorefrontDraft(
          String id, Map<String, dynamic> body) =>
      apiService.updateStorefrontDraft(id, body);

  Future<Map<String, dynamic>> publishStorefrontRevision(
          String id, int version) =>
      apiService.publishStorefrontRevision(id, version);

  Future<Map<String, dynamic>> unpublishStorefrontRevision(
          String id, int version) =>
      apiService.unpublishStorefrontRevision(id, version);
  Future<DashboardStats> getDashboardStats(
          {Map<String, String> filters = const {}}) =>
      apiService.getDashboardStats(filters: filters);
  Future<BannerImageUpload> uploadBannerImage({
    required List<int> bytes,
    required String filename,
    required String placement,
  }) =>
      apiService.uploadBannerImage(
        bytes: bytes,
        filename: filename,
        placement: placement,
      );

  Future<String> uploadImage(
          {required List<int> bytes,
          required String filename,
          String folder = 'categories'}) =>
      apiService.uploadImage(bytes: bytes, filename: filename, folder: folder);
}
