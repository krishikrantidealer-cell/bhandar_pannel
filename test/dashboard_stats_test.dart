import 'package:flutter_test/flutter_test.dart';
import 'package:bhandar_pannel/models/dashboard_stats.dart';

void main() {
  group('DashboardStats backend response parsing', () {
    test('parses only supplied database-backed summary and lists', () {
      final stats = DashboardStats.fromJson({
        'totalProducts': 14,
        'inactiveProducts': 2,
        'activeCategories': 5,
        'blockedCustomers': 1,
        'totalOrders': 22,
        'totalNetOnlineRevenue': 8750.25,
        'lowStockVariantCount': 3,
        'activeCoupons': 2,
        'scheduledCoupons': 1,
        'expiredCoupons': 3,
        'openOfflineCaseCount': 4,
        'pendingManualRefundCount': 2,
        'shipmentIssueCount': 1,
        'activeBanners': 3,
        'publishedBlogs': 5,
        'draftBlogs': 2,
        'pendingReviews': 6,
        'hasPublishedStorefront': true,
        'hasDraftStorefront': true,
        'payments': {
          'onlineCaptured': 9000,
          'onlineRefunded': 249.75,
          'codDue': 1200,
          'codCollected': 600,
          'pendingManualRefunds': 300,
          'completedManualRefunds': 90,
        },
        'readiness': {
          'mongodb': true,
          'redis': true,
          'gcsConfigured': true,
          'reviewGcsConfigured': true,
          'razorpayConfigured': true,
          'shippingQuoteConfigured': false,
          'shippingOperationsConfigured': true,
        },
        'averageNetOnlineRevenuePerPaidOrder': 1250.04,
        'revenueTrend': [
          {'date': '2026-11-20', 'amount': 1000, 'orders': 2},
        ],
        'recentOrders': [
          {
            'orderId': 'order-id',
            'orderNumber': 'KB-100',
            'status': 'CONFIRMED',
            'customerName': 'Asha Patel',
            'itemCount': 2,
            'totalAmount': 540,
            'createdAt': '2026-11-20T10:00:00.000Z',
          },
        ],
        'lowStockVariants': [
          {
            'productId': 'product-id',
            'title': 'Neem Oil',
            'variantId': 'variant-id',
            'sku': 'NO-1L',
            'variantLabel': '1 L',
            'stock': 2,
          },
        ],
        'attentionOrders': [
          {
            'orderId': 'order-id',
            'orderNumber': 'KB-100',
            'status': 'HOLD',
            'customerName': 'Asha Patel',
            'attentionReason': 'HOLD',
            'pendingReturnItems': 0,
            'updatedAt': '2026-11-20T10:00:00.000Z',
          },
        ],
        'generatedAt': '2026-11-26T10:00:00.000Z',
      });

      expect(stats.totalNetOnlineRevenue, 8750.25);
      expect(stats.inactiveProducts, 2);
      expect(stats.blockedCustomers, 1);
      expect(stats.scheduledCoupons, 1);
      expect(stats.expiredCoupons, 3);
      expect(stats.openOfflineCaseCount, 4);
      expect(stats.pendingManualRefundCount, 2);
      expect(stats.shipmentIssueCount, 1);
      expect(stats.activeBanners, 3);
      expect(stats.publishedBlogs, 5);
      expect(stats.draftBlogs, 2);
      expect(stats.pendingReviews, 6);
      expect(stats.hasPublishedStorefront, isTrue);
      expect(stats.hasDraftStorefront, isTrue);
      expect(stats.payments.codCollected, 600);
      expect(stats.payments.pendingManualRefunds, 300);
      expect(stats.payments.completedManualRefunds, 90);
      expect(stats.readiness.mongodb, isTrue);
      expect(stats.readiness.shippingQuoteConfigured, isFalse);
      expect(stats.revenueTrend.single.label, '11-20');
      expect(stats.recentOrders.single.itemCount, 2);
      expect(stats.lowStockVariants.single.stock, 2);
      expect(stats.attentionOrders.single.attentionReason, 'HOLD');
    });

    test(
        'does not invent metric values or records when the backend returns empty data',
        () {
      const stats = DashboardStats();
      expect(stats.totalProducts, 0);
      expect(stats.totalNetOnlineRevenue, 0);
      expect(stats.revenueTrend, isEmpty);
      expect(stats.recentOrders, isEmpty);
      expect(stats.lowStockVariants, isEmpty);
      expect(stats.attentionOrders, isEmpty);
    });
  });
}
