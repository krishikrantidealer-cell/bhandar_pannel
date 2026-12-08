class RevenueDataPoint {
  final String date;
  final double amount;
  final int orders;

  const RevenueDataPoint(
      {required this.date, required this.amount, required this.orders});

  String get label => date.length >= 10 ? date.substring(5) : date;

  factory RevenueDataPoint.fromJson(Map<String, dynamic> json) =>
      RevenueDataPoint(
        date: json['date']?.toString() ?? '',
        amount: _doubleValue(json['amount']),
        orders: _intValue(json['orders']),
      );
}

class DashboardOrder {
  final String orderId;
  final String orderNumber;
  final String status;
  final String customerName;
  final int itemCount;
  final double totalAmount;
  final String attentionReason;
  final List<String> fulfillmentStatuses;
  final String customerPhone;
  final String paymentStatus;
  final String paymentType;
  final DateTime? createdAt;

  const DashboardOrder(
      {required this.orderId,
      required this.orderNumber,
      required this.status,
      required this.customerName,
      required this.itemCount,
      required this.totalAmount,
      this.attentionReason = '',
      this.fulfillmentStatuses = const [],
      this.customerPhone = '',
      this.paymentStatus = '',
      this.paymentType = '',
      this.createdAt});

  factory DashboardOrder.fromJson(Map<String, dynamic> json) => DashboardOrder(
        orderId: json['orderId']?.toString() ?? '',
        orderNumber: json['orderNumber']?.toString() ?? '',
        status: json['status']?.toString() ?? '',
        customerName: json['customerName']?.toString() ?? '',
        itemCount: _intValue(json['itemCount']),
        totalAmount: _doubleValue(json['totalAmount']),
        attentionReason: json['attentionReason']?.toString() ?? '',
        fulfillmentStatuses: (json['fulfillmentStatuses'] as List? ?? [])
            .map((v) => v.toString())
            .toList(),
        customerPhone: json['customerPhone']?.toString() ?? '',
        paymentStatus: json['paymentStatus']?.toString() ?? '',
        paymentType: json['paymentType']?.toString() ?? '',
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      );
}

class DashboardLowStockVariant {
  final String productId;
  final String title;
  final String variantId;
  final String sku;
  final String variantLabel;
  final int stock;
  final String imageUrl;

  const DashboardLowStockVariant(
      {required this.productId,
      required this.title,
      required this.variantId,
      required this.sku,
      required this.variantLabel,
      required this.stock,
      this.imageUrl = ''});

  factory DashboardLowStockVariant.fromJson(Map<String, dynamic> json) =>
      DashboardLowStockVariant(
        productId: json['productId']?.toString() ?? '',
        title: json['title']?.toString() ?? '',
        variantId: json['variantId']?.toString() ?? '',
        sku: json['sku']?.toString() ?? '',
        variantLabel: json['variantLabel']?.toString() ?? '',
        stock: _intValue(json['stock']),
        imageUrl: json['imageUrl']?.toString() ?? '',
      );
}

class DashboardAttentionOrder {
  final String orderId;
  final String orderNumber;
  final String status;
  final String customerName;
  final String attentionReason;
  final int pendingReturnItems;
  final DateTime? updatedAt;

  const DashboardAttentionOrder(
      {required this.orderId,
      required this.orderNumber,
      required this.status,
      required this.customerName,
      required this.attentionReason,
      required this.pendingReturnItems,
      this.updatedAt});

  factory DashboardAttentionOrder.fromJson(Map<String, dynamic> json) =>
      DashboardAttentionOrder(
        orderId: json['orderId']?.toString() ?? '',
        orderNumber: json['orderNumber']?.toString() ?? '',
        status: json['status']?.toString() ?? '',
        customerName: json['customerName']?.toString() ?? '',
        attentionReason: json['attentionReason']?.toString() ?? '',
        pendingReturnItems: _intValue(json['pendingReturnItems']),
        updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
      );
}

class DashboardStats {
  final int totalCustomers;
  final int newCustomers;
  final int outOfStockVariantCount;
  final int attentionOrderCount;
  final int pendingFulfillmentCount;
  final int heldOrderCount;
  final int returnRequestCount;
  final DashboardPayments payments;
  final List<DashboardStatusCount> orderStatuses;
  final List<DashboardTopProduct> topProducts;
  final List<DashboardOrder> attentionRows;
  final DashboardOperations operations;
  final String periodFrom;
  final String periodTo;

  final int totalProducts;
  final int inactiveProducts;
  final int activeCategories;
  final int blockedCustomers;
  final int totalOrders;
  final double totalNetOnlineRevenue;
  final int allTimeTotalOrders;
  final int allTimeCompletedOrders;
  final int allTimeProcessingOrders;
  final double allTimeTotalRevenue;
  final int lowStockVariantCount;
  final int activeCoupons;
  final int scheduledCoupons;
  final int expiredCoupons;
  final int openOfflineCaseCount;
  final int pendingManualRefundCount;
  final int shipmentIssueCount;
  final int activeBanners;
  final int publishedBlogs;
  final int draftBlogs;
  final int pendingReviews;
  final bool hasPublishedStorefront;
  final bool hasDraftStorefront;
  final DashboardReadiness readiness;
  final double averageNetOnlineRevenuePerPaidOrder;
  final List<RevenueDataPoint> revenueTrend;
  final List<DashboardOrder> recentOrders;
  final List<DashboardLowStockVariant> lowStockVariants;
  final List<DashboardAttentionOrder> attentionOrders;
  final DateTime? generatedAt;

  const DashboardStats(
      {this.totalCustomers = 0,
      this.newCustomers = 0,
      this.outOfStockVariantCount = 0,
      this.attentionOrderCount = 0,
      this.pendingFulfillmentCount = 0,
      this.heldOrderCount = 0,
      this.returnRequestCount = 0,
      this.payments = const DashboardPayments(),
      this.orderStatuses = const [],
      this.topProducts = const [],
      this.attentionRows = const [],
      this.operations = const DashboardOperations(),
      this.periodFrom = '',
      this.periodTo = '',
      this.totalProducts = 0,
      this.inactiveProducts = 0,
      this.activeCategories = 0,
      this.blockedCustomers = 0,
      this.totalOrders = 0,
      this.totalNetOnlineRevenue = 0,
      this.allTimeTotalOrders = 0,
      this.allTimeCompletedOrders = 0,
      this.allTimeProcessingOrders = 0,
      this.allTimeTotalRevenue = 0,
      this.lowStockVariantCount = 0,
      this.activeCoupons = 0,
      this.scheduledCoupons = 0,
      this.expiredCoupons = 0,
      this.openOfflineCaseCount = 0,
      this.pendingManualRefundCount = 0,
      this.shipmentIssueCount = 0,
      this.activeBanners = 0,
      this.publishedBlogs = 0,
      this.draftBlogs = 0,
      this.pendingReviews = 0,
      this.hasPublishedStorefront = false,
      this.hasDraftStorefront = false,
      this.readiness = const DashboardReadiness(),
      this.averageNetOnlineRevenuePerPaidOrder = 0,
      this.revenueTrend = const [],
      this.recentOrders = const [],
      this.lowStockVariants = const [],
      this.attentionOrders = const [],
      this.generatedAt});

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(String key, T Function(Map<String, dynamic>) parser) {
      final value = json[key];
      if (value is! List) return <T>[];
      return value
          .whereType<Map>()
          .map((item) => parser(Map<String, dynamic>.from(item)))
          .toList();
    }

    return DashboardStats(
      totalCustomers: _intValue(json['totalCustomers']),
      newCustomers: _intValue(json['newCustomers']),
      outOfStockVariantCount: _intValue(json['outOfStockVariantCount']),
      attentionOrderCount: _intValue(json['attentionOrderCount']),
      pendingFulfillmentCount: _intValue(json['pendingFulfillmentCount']),
      heldOrderCount: _intValue(json['heldOrderCount']),
      returnRequestCount: _intValue(json['returnRequestCount']),
      payments: DashboardPayments.fromJson(
          Map<String, dynamic>.from(json['payments'] as Map? ?? {})),
      operations: DashboardOperations.fromJson(
          Map<String, dynamic>.from(json['operations'] as Map? ?? {})),
      orderStatuses: parseList('orderStatuses', DashboardStatusCount.fromJson),
      topProducts: parseList('topProducts', DashboardTopProduct.fromJson),
      attentionRows: parseList('attentionOrders', DashboardOrder.fromJson),
      periodFrom: (json['period'] as Map?)?['from']?.toString() ?? '',
      periodTo: (json['period'] as Map?)?['to']?.toString() ?? '',
      totalProducts: _intValue(json['totalProducts']),
      inactiveProducts: _intValue(json['inactiveProducts']),
      activeCategories: _intValue(json['activeCategories']),
      blockedCustomers: _intValue(json['blockedCustomers']),
      totalOrders: _intValue(json['totalOrders']),
      totalNetOnlineRevenue: _doubleValue(json['totalNetOnlineRevenue']),
      allTimeTotalOrders: _intValue(json['allTimeTotalOrders']),
      allTimeCompletedOrders: _intValue(json['allTimeCompletedOrders']),
      allTimeProcessingOrders: _intValue(json['allTimeProcessingOrders']),
      allTimeTotalRevenue: _doubleValue(json['allTimeTotalRevenue']),
      lowStockVariantCount: _intValue(json['lowStockVariantCount']),
      activeCoupons: _intValue(json['activeCoupons']),
      scheduledCoupons: _intValue(json['scheduledCoupons']),
      expiredCoupons: _intValue(json['expiredCoupons']),
      openOfflineCaseCount: _intValue(json['openOfflineCaseCount']),
      pendingManualRefundCount: _intValue(json['pendingManualRefundCount']),
      shipmentIssueCount: _intValue(json['shipmentIssueCount']),
      activeBanners: _intValue(json['activeBanners']),
      publishedBlogs: _intValue(json['publishedBlogs']),
      draftBlogs: _intValue(json['draftBlogs']),
      pendingReviews: _intValue(json['pendingReviews']),
      hasPublishedStorefront: json['hasPublishedStorefront'] == true,
      hasDraftStorefront: json['hasDraftStorefront'] == true,
      readiness: DashboardReadiness.fromJson(
          Map<String, dynamic>.from(json['readiness'] as Map? ?? {})),
      averageNetOnlineRevenuePerPaidOrder:
          _doubleValue(json['averageNetOnlineRevenuePerPaidOrder']),
      revenueTrend: parseList('revenueTrend', RevenueDataPoint.fromJson),
      recentOrders: parseList('recentOrders', DashboardOrder.fromJson),
      lowStockVariants:
          parseList('lowStockVariants', DashboardLowStockVariant.fromJson),
      attentionOrders:
          parseList('attentionOrders', DashboardAttentionOrder.fromJson),
      generatedAt: DateTime.tryParse(json['generatedAt']?.toString() ?? ''),
    );
  }
}

int _intValue(dynamic value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
double _doubleValue(dynamic value) => value is num
    ? value.toDouble()
    : double.tryParse(value?.toString() ?? '') ?? 0;

class DashboardPayments {
  final double onlineCaptured,
      onlineRefunded,
      codDue,
      codCollected,
      pendingManualRefunds,
      completedManualRefunds;
  const DashboardPayments(
      {this.onlineCaptured = 0,
      this.onlineRefunded = 0,
      this.codDue = 0,
      this.codCollected = 0,
      this.pendingManualRefunds = 0,
      this.completedManualRefunds = 0});
  factory DashboardPayments.fromJson(Map<String, dynamic> j) =>
      DashboardPayments(
          onlineCaptured: _doubleValue(j['onlineCaptured']),
          onlineRefunded: _doubleValue(j['onlineRefunded']),
          codDue: _doubleValue(j['codDue']),
          codCollected: _doubleValue(j['codCollected']),
          pendingManualRefunds: _doubleValue(j['pendingManualRefunds']),
          completedManualRefunds: _doubleValue(j['completedManualRefunds']));
}

class DashboardReadiness {
  final bool mongodb;
  final bool redis;
  final bool gcsConfigured;
  final bool reviewGcsConfigured;
  final bool razorpayConfigured;
  final bool shippingQuoteConfigured;
  final bool shippingOperationsConfigured;

  const DashboardReadiness({
    this.mongodb = false,
    this.redis = false,
    this.gcsConfigured = false,
    this.reviewGcsConfigured = false,
    this.razorpayConfigured = false,
    this.shippingQuoteConfigured = false,
    this.shippingOperationsConfigured = false,
  });

  factory DashboardReadiness.fromJson(Map<String, dynamic> j) =>
      DashboardReadiness(
        mongodb: j['mongodb'] == true,
        redis: j['redis'] == true,
        gcsConfigured: j['gcsConfigured'] == true,
        reviewGcsConfigured: j['reviewGcsConfigured'] == true,
        razorpayConfigured: j['razorpayConfigured'] == true,
        shippingQuoteConfigured: j['shippingQuoteConfigured'] == true,
        shippingOperationsConfigured: j['shippingOperationsConfigured'] == true,
      );
}

class DashboardStatusCount {
  final String status;
  final int count;
  const DashboardStatusCount({required this.status, required this.count});
  factory DashboardStatusCount.fromJson(Map<String, dynamic> j) =>
      DashboardStatusCount(
          status: j['status']?.toString() ?? '', count: _intValue(j['count']));
}

class DashboardTopProduct {
  final String productId,
      title,
      imageUrl,
      categoryName,
      brandName,
      variantSummary;
  final int units, variantCount, availableStock;
  final double merchandiseValue, price, mrp;
  const DashboardTopProduct(
      {required this.productId,
      required this.title,
      required this.units,
      required this.merchandiseValue,
      this.imageUrl = '',
      this.categoryName = '',
      this.brandName = '',
      this.variantSummary = '',
      this.variantCount = 0,
      this.availableStock = 0,
      this.price = 0,
      this.mrp = 0});
  factory DashboardTopProduct.fromJson(Map<String, dynamic> j) =>
      DashboardTopProduct(
          productId: j['productId']?.toString() ?? '',
          title: j['title']?.toString() ?? '',
          units: _intValue(j['units']),
          merchandiseValue: _doubleValue(j['merchandiseValue']),
          imageUrl: j['imageUrl']?.toString() ?? '',
          categoryName: j['categoryName']?.toString() ?? '',
          brandName: j['brandName']?.toString() ?? '',
          variantSummary: j['variantSummary']?.toString() ?? '',
          variantCount: _intValue(j['variantCount']),
          availableStock: _intValue(j['availableStock']),
          price: _doubleValue(j['price']),
          mrp: _doubleValue(j['mrp']));
}

class DashboardOperations {
  final int page, pageSize, recentCount, attentionCount, stockCount;
  const DashboardOperations(
      {this.page = 1,
      this.pageSize = 8,
      this.recentCount = 0,
      this.attentionCount = 0,
      this.stockCount = 0});
  factory DashboardOperations.fromJson(Map<String, dynamic> j) =>
      DashboardOperations(
          page: _intValue(j['page'] ?? 1),
          pageSize: _intValue(j['pageSize'] ?? 8),
          recentCount: _intValue(j['recentCount']),
          attentionCount: _intValue(j['attentionCount']),
          stockCount: _intValue(j['stockCount']));
}
