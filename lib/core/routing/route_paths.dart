class RoutePaths {
  static const String login = '/login';
  static const String resetPassword = '/reset-password';
  static const String dashboard = '/';
  static const String products = '/products';
  static const String blogs = '/blogs';
  static const String productNew = '/products/new';
  static const String productDetails = '/products/:id';
  static const String productEdit = '/products/:id/edit';
  static const String categories = '/categories';
  static const String collections = '/collections';
  static const String banners = '/banners';
  static const String orders = '/orders';
  static const String customers = '/customers';
  static const String customerDetails = '/customers/:id';
  static const String orderDetails = '/orders/:id';

  static String productsTab(int tabIndex) =>
      tabIndex <= 0 ? products : '$products?tab=$tabIndex';

  static String ordersStatus(String? status) {
    final normalized = status?.trim().toUpperCase() ?? '';
    if (normalized.isEmpty) return orders;
    return Uri(path: orders, queryParameters: {'status': normalized})
        .toString();
  }
}
