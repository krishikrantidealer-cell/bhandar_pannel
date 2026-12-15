import 'package:flutter/material.dart';

enum OrderStatus {
  notConfirmed,
  confirmed,
  shipped,
  rackUp,
  inTransit,
  outForDelivery,
  delivered,
  rtoInTransit,
  rtoDelivered,
  hold,
  delayed,
  lost,
  cancelled,
  refunded,
  failed,
}

extension OrderStatusX on OrderStatus {
  static const adminFilters = [
    OrderStatus.notConfirmed,
    OrderStatus.confirmed,
    OrderStatus.shipped,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
    OrderStatus.cancelled,
    OrderStatus.rtoInTransit
  ];
  String get monitoringApiValue => switch (this) {
        OrderStatus.confirmed => 'PROCESSING',
        OrderStatus.rtoInTransit => 'RTO',
        _ => apiValue.toUpperCase(),
      };
  String get label {
    switch (this) {
      case OrderStatus.notConfirmed:
        return 'Pending';
      case OrderStatus.refunded:
        return 'Refunded';
      case OrderStatus.failed:
        return 'Failed';
      case OrderStatus.confirmed:
        return 'Processing';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.rackUp:
        return 'Rack Up';
      case OrderStatus.inTransit:
        return 'In-Transit';
      case OrderStatus.outForDelivery:
        return 'Out for Delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.rtoInTransit:
        return 'RTO';
      case OrderStatus.rtoDelivered:
        return 'RTO Delivered';
      case OrderStatus.hold:
        return 'Hold';
      case OrderStatus.delayed:
        return 'Delayed';
      case OrderStatus.lost:
        return 'Lost';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  String get apiValue {
    switch (this) {
      case OrderStatus.notConfirmed:
        return 'pending';
      case OrderStatus.refunded:
        return 'refunded';
      case OrderStatus.failed:
        return 'failed';
      case OrderStatus.confirmed:
        return 'confirmed';
      case OrderStatus.shipped:
        return 'shipped';
      case OrderStatus.rackUp:
        return 'rack_up';
      case OrderStatus.inTransit:
        return 'in_transit';
      case OrderStatus.outForDelivery:
        return 'out_for_delivery';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.rtoInTransit:
        return 'rto_in_transit';
      case OrderStatus.rtoDelivered:
        return 'rto_delivered';
      case OrderStatus.hold:
        return 'hold';
      case OrderStatus.delayed:
        return 'delayed';
      case OrderStatus.lost:
        return 'lost';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  Color get badgeBg {
    switch (this) {
      case OrderStatus.refunded:
      case OrderStatus.failed:
        return const Color(0xFFFEE2E2);
      case OrderStatus.notConfirmed:
        return const Color(0xFFFCEAE6);
      case OrderStatus.confirmed:
        return const Color(0xFFE2F0D9);
      case OrderStatus.shipped:
        return const Color(0xFFD9E8FB);
      case OrderStatus.rackUp:
        return const Color(0xFFD1E1EB);
      case OrderStatus.inTransit:
        return const Color(0xFFFCF0D3);
      case OrderStatus.outForDelivery:
        return const Color(0xFF8A1C14);
      case OrderStatus.delivered:
        return const Color(0xFF38761D);
      case OrderStatus.rtoInTransit:
        return const Color(0xFF3F606F);
      case OrderStatus.rtoDelivered:
        return const Color(0xFFE1D5E7);
      case OrderStatus.hold:
        return const Color(0xFF4A86E8);
      case OrderStatus.delayed:
        return const Color(0xFFE69138);
      case OrderStatus.lost:
        return const Color(0xFFD9EAD3);
      case OrderStatus.cancelled:
        return const Color(0xFFF8CECC);
    }
  }

  Color get badgeFg {
    switch (this) {
      case OrderStatus.refunded:
      case OrderStatus.failed:
        return const Color(0xFF991B1B);
      case OrderStatus.notConfirmed:
        return const Color(0xFF9C4221);
      case OrderStatus.confirmed:
        return const Color(0xFF2E7D32);
      case OrderStatus.shipped:
        return const Color(0xFF1565C0);
      case OrderStatus.rackUp:
        return const Color(0xFF37474F);
      case OrderStatus.inTransit:
        return const Color(0xFFD97706);
      case OrderStatus.outForDelivery:
        return Colors.white;
      case OrderStatus.delivered:
        return Colors.white;
      case OrderStatus.rtoInTransit:
        return Colors.white;
      case OrderStatus.rtoDelivered:
        return const Color(0xFF6B21A8);
      case OrderStatus.hold:
        return Colors.white;
      case OrderStatus.delayed:
        return Colors.white;
      case OrderStatus.lost:
        return const Color(0xFF365314);
      case OrderStatus.cancelled:
        return const Color(0xFF991B1B);
    }
  }

  static OrderStatus fromString(String? val) {
    if (val == null || val.isEmpty) return OrderStatus.notConfirmed;
    final s =
        val.toLowerCase().trim().replaceAll('-', '_').replaceAll(' ', '_');
    switch (s) {
      case 'not_confirmed':
      case 'pending':
        return OrderStatus.notConfirmed;
      case 'confirmed':
      case 'processing':
        return OrderStatus.confirmed;
      case 'shipped':
        return OrderStatus.shipped;
      case 'rack_up':
      case 'rackup':
        return OrderStatus.rackUp;
      case 'in_transit':
      case 'intransit':
        return OrderStatus.inTransit;
      case 'out_for_delivery':
      case 'outfordelivery':
        return OrderStatus.outForDelivery;
      case 'delivered':
      case 'completed':
        return OrderStatus.delivered;
      case 'rto':
      case 'rto_in_transit':
      case 'rtointransit':
        return OrderStatus.rtoInTransit;
      case 'rto_delivered':
      case 'rtodelivered':
        return OrderStatus.rtoDelivered;
      case 'hold':
      case 'on_hold':
        return OrderStatus.hold;
      case 'delayed':
        return OrderStatus.delayed;
      case 'lost':
        return OrderStatus.lost;
      case 'cancelled':
      case 'canceled':
        return OrderStatus.cancelled;
      case 'refunded':
        return OrderStatus.refunded;
      case 'failed':
        return OrderStatus.failed;
      default:
        return OrderStatus.notConfirmed;
    }
  }
}

class OrderItem {
  final String itemOrderId;
  final String itemStatus;
  final String returnStatus;
  final String productId;
  final String title;
  final String? variantTitle;
  final String? sku;
  final int quantity;
  final double listPrice;
  final double discountAmount;
  final double discountPercentage;
  final double unitPrice;
  final double? unitCostPrice;
  final double taxAmount;
  final double totalAmount;
  final String? image;
  final String categoryName;
  final String hsnCode;
  final String packSummary;
  final String cancellationReason;
  final String returnReason;

  OrderItem({
    this.itemOrderId = '',
    this.itemStatus = '',
    this.returnStatus = '',
    required this.productId,
    required this.title,
    this.variantTitle,
    this.sku,
    required this.quantity,
    this.listPrice = 0.0,
    this.discountAmount = 0.0,
    this.discountPercentage = 0.0,
    required this.unitPrice,
    this.unitCostPrice,
    this.taxAmount = 0.0,
    required this.totalAmount,
    this.image,
    this.categoryName = '',
    this.hsnCode = '',
    this.packSummary = '',
    this.cancellationReason = '',
    this.returnReason = '',
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    double price = 0.0;
    if (json['price'] != null) {
      price = (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : (double.tryParse(json['price']?.toString() ?? '0') ?? 0.0);
    } else if (json['unitPrice'] != null) {
      price = (json['unitPrice'] is num)
          ? (json['unitPrice'] as num).toDouble()
          : (double.tryParse(json['unitPrice']?.toString() ?? '0') ?? 0.0);
    }

    int qty = 1;
    if (json['quantity'] != null) {
      qty = json['quantity'] is int
          ? json['quantity']
          : (int.tryParse(json['quantity']?.toString() ?? '1') ?? 1);
    }

    double tot = price * qty;
    if (json['totalAmount'] != null) {
      tot = (json['totalAmount'] is num)
          ? (json['totalAmount'] as num).toDouble()
          : (double.tryParse(json['totalAmount']?.toString() ?? '0') ?? tot);
    }

    final rawSku =
        (json['sku'] ?? json['variantSku'] ?? json['variant_sku'] ?? '')
            .toString()
            .trim();
    final rawVariantTitle = ((json['variantSnapshot'] as Map?)?['label'] ??
            json['variantTitle'] ??
            json['variant_title'] ??
            json['option'] ??
            '')
        .toString()
        .trim();

    String? imageUrl;
    var rawImage = json['image'] ??
        json['imageUrl'] ??
        json['img'] ??
        json['featuredImage'] ??
        json['productImage'];

    if (rawImage != null) {
      if (rawImage is String) {
        imageUrl = rawImage;
      } else if (rawImage is Map) {
        imageUrl = (rawImage['src'] ??
                rawImage['url'] ??
                rawImage['original'] ??
                rawImage['medium'] ??
                rawImage['low'])
            ?.toString();
      }
    }

    if (imageUrl == null &&
        json['images'] is List &&
        (json['images'] as List).isNotEmpty) {
      final first = json['images'][0];
      if (first is Map) {
        imageUrl = (first['src'] ??
                first['url'] ??
                first['original'] ??
                first['medium'] ??
                first['low'])
            ?.toString();
      } else {
        imageUrl = first?.toString();
      }
    }

    if (imageUrl != null) {
      imageUrl = imageUrl.trim();
      if (imageUrl.startsWith('/uploads/')) {
        imageUrl =
            'https://backend-bhandar-205278744741.asia-south1.run.app$imageUrl';
      } else if (imageUrl.isEmpty) {
        imageUrl = null;
      }
    }

    final productSnap = json['productSnapshot'] as Map? ?? const {};
    final variantSnap = json['variantSnapshot'] as Map? ?? const {};
    final cancellationMap = json['cancellation'] as Map? ?? const {};
    final returnMap = json['return'] as Map? ?? const {};
    final listP = (json['listPrice'] as num?)?.toDouble() ?? price;
    final discAmt = (json['discountAmount'] as num?)?.toDouble() ?? 0.0;
    final discPct = (json['discountPercentage'] as num?)?.toDouble() ?? 0.0;
    final taxAmt = (json['taxAmount'] as num?)?.toDouble() ?? 0.0;

    final pSize = variantSnap['packSize'];
    final pUnit = (variantSnap['packSizeUnit'] ?? variantSnap['unit'] ?? '')
        .toString()
        .trim();
    final pQty = variantSnap['packQuantity'];
    String packStr = '';
    if (pSize != null && pUnit.isNotEmpty) {
      final sizeNum = (pSize is num && pSize % 1 == 0)
          ? pSize.toInt().toString()
          : pSize.toString();
      if (pQty is num && pQty > 1) {
        packStr = '$sizeNum $pUnit × ${pQty.toInt()}';
      } else {
        packStr = '$sizeNum $pUnit';
      }
    }

    return OrderItem(
      unitCostPrice: (json['unitCostPrice'] as num?)?.toDouble(),
      itemOrderId: (json['itemOrderId'] ?? '').toString(),
      itemStatus: (json['itemStatus'] ?? '').toString(),
      returnStatus: (returnMap['status'] ?? '').toString(),
      productId: (json['productId'] ?? json['product_id'] ?? json['id'] ?? '')
          .toString(),
      title: (productSnap['title'] ?? json['name'] ?? json['title'] ?? '')
          .toString(),
      variantTitle: rawVariantTitle.isNotEmpty ? rawVariantTitle : null,
      sku: rawSku.isNotEmpty
          ? rawSku
          : (rawVariantTitle.isNotEmpty ? rawVariantTitle : null),
      quantity: qty,
      listPrice: listP,
      discountAmount: discAmt,
      discountPercentage: discPct,
      unitPrice: price,
      taxAmount: taxAmt,
      totalAmount: (json['lineTotal'] as num?)?.toDouble() ?? tot,
      image: imageUrl,
      categoryName: (productSnap['categoryName'] ?? '').toString().trim(),
      hsnCode: (productSnap['hsnCode'] ?? '').toString().trim(),
      packSummary: packStr,
      cancellationReason: (cancellationMap['reason'] ?? '').toString().trim(),
      returnReason: (returnMap['reason'] ?? '').toString().trim(),
    );
  }

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'name': title,
        'title': title,
        'variantTitle': variantTitle,
        'sku': sku,
        'quantity': quantity,
        'price': unitPrice,
        'unitPrice': unitPrice,
        'totalAmount': totalAmount,
        'image': image,
      };
}

class OrderSummary {
  final double totalValue;
  final int pendingCount;
  final int confirmedCount;
  final int shippedCount;
  final int deliveredCount;

  const OrderSummary({
    this.totalValue = 0.0,
    this.pendingCount = 0,
    this.confirmedCount = 0,
    this.shippedCount = 0,
    this.deliveredCount = 0,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) {
    return OrderSummary(
      totalValue: (json['totalValue'] as num?)?.toDouble() ?? 0.0,
      pendingCount: (json['pendingCount'] as num?)?.toInt() ?? 0,
      confirmedCount: (json['confirmedCount'] as num?)?.toInt() ?? 0,
      shippedCount: (json['shippedCount'] as num?)?.toInt() ?? 0,
      deliveredCount: (json['deliveredCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class OrderModel {
  final String notes;
  final String checkoutNote;
  final List<Map<String, dynamic>> fulfillments;
  final List<Map<String, dynamic>> refunds;
  final List<Map<String, dynamic>> transactions;
  final List<Map<String, dynamic>> statusHistory;
  final String id;
  final String orderNumber;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String? customerEmail;
  final String shippingAddress;
  final String billingAddress;
  final String shippingCity;
  final String shippingVillageArea;
  final String shippingState;
  final String shippingPincode;
  final List<OrderItem> items;
  final double subtotal;
  final double productSavingsTotal;
  final double couponDiscountTotal;
  final double discount;
  final double taxTotal;
  final double deliveryCharge;
  final double codCharges;
  final double providerDeliveryCost;
  final double providerCodCost;
  final double cancelledAmount;
  final double refundedTotal;
  final double manualRefundTotal;
  final double originalOrderTotal;
  final double totalAmount;
  final double advanceAmountPaid;
  final double onlineAmountCaptured;
  final double codDue;
  final double remainingAmount;
  final double paidPercentage;
  final String couponCode;
  final String paymentMethod;
  final String paymentStatus;

  String get paymentStatusLabel => switch (paymentStatus.toUpperCase()) {
        'PARTIALLY_PAID' => 'Partially Paid',
        'PREPAID' => 'Prepaid',
        'CAPTURED' when paymentMethod == 'PARTIAL' && codDue > 0 =>
          'Partially Paid',
        'CAPTURED' when paymentMethod != 'COD' => 'Prepaid',
        'FAILED' => 'Failed',
        _ => 'Pending',
      };

  String get paymentMethodLabel => switch (paymentMethod.toUpperCase()) {
        'PREPAID' || 'ONLINE' => 'Online',
        'PARTIAL' => 'Partial Paid',
        'COD' => 'COD',
        _ => '—',
      };
  final String paymentProvider;
  final String providerOrderId;
  final String inventoryReservationStatus;
  final String courierName;
  final String awbNumber;
  final String courierStatus;
  final Map<String, dynamic>? customerCancellationRequest;
  final Map<String, dynamic>? customerReturnRequest;
  final String customerType;
  final String shopName;
  final String assignedAgent;
  final String source;
  final OrderStatus status;
  final String adminOrderStatus;
  String get adminOrderStatusLabel => switch (adminOrderStatus.toUpperCase()) {
        'PENDING' => 'Pending',
        'PROCESSING' => 'Processing',
        'SHIPPED' => 'Shipped',
        'OUT_FOR_DELIVERY' => 'Out for delivery',
        'DELIVERED' => 'Delivered',
        'CANCELLED' => 'Cancelled',
        'RTO' => 'RTO',
        _ => 'Pending',
      };
  final DateTime createdAt;
  final DateTime? deliveredAt;

  OrderModel({
    this.notes = '',
    this.checkoutNote = '',
    this.fulfillments = const [],
    this.refunds = const [],
    this.transactions = const [],
    this.statusHistory = const [],
    required this.id,
    required this.orderNumber,
    this.customerId = '',
    required this.customerName,
    required this.customerPhone,
    this.customerEmail,
    required this.shippingAddress,
    this.billingAddress = '',
    this.shippingCity = '',
    this.shippingVillageArea = '',
    this.shippingState = '',
    this.shippingPincode = '',
    required this.items,
    required this.subtotal,
    this.productSavingsTotal = 0.0,
    this.couponDiscountTotal = 0.0,
    this.discount = 0.0,
    this.taxTotal = 0.0,
    this.deliveryCharge = 0.0,
    this.codCharges = 0.0,
    this.providerDeliveryCost = 0.0,
    this.providerCodCost = 0.0,
    this.cancelledAmount = 0.0,
    this.refundedTotal = 0.0,
    this.manualRefundTotal = 0.0,
    this.originalOrderTotal = 0.0,
    required this.totalAmount,
    this.advanceAmountPaid = 0.0,
    this.onlineAmountCaptured = 0.0,
    this.codDue = 0.0,
    this.remainingAmount = 0.0,
    this.paidPercentage = 0.0,
    this.couponCode = '',
    this.paymentMethod = '',
    this.paymentStatus = '',
    this.paymentProvider = '',
    this.providerOrderId = '',
    this.inventoryReservationStatus = '',
    this.courierName = '',
    this.awbNumber = '',
    this.courierStatus = '',
    this.customerCancellationRequest,
    this.customerReturnRequest,
    this.customerType = 'Customer',
    this.shopName = '',
    this.assignedAgent = '',
    this.source = 'Storefront',
    this.status = OrderStatus.notConfirmed,
    this.adminOrderStatus = 'PENDING',
    required this.createdAt,
    this.deliveredAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['adminOrderStatus'] ??
            json['overallStatus'] ??
            json['status'] ??
            json['orderStatus'] ??
            '')
        .toString();
    final oStatus = OrderStatusX.fromString(rawStatus);

    List<OrderItem> itemsList = [];
    final rawItems = json['lineItems'] ?? json['items'];
    if (rawItems != null && rawItems is List) {
      itemsList = rawItems
          .map((i) => OrderItem.fromJson(Map<String, dynamic>.from(i)))
          .toList();
    }

    final customer = json['customerSnapshot'] as Map? ?? const {};
    final shipping = json['shippingAddress'] is Map
        ? json['shippingAddress'] as Map
        : const {};
    String custName = [
      customer['firstName'] ?? shipping['firstName'],
      customer['lastName'] ?? shipping['lastName']
    ].whereType<String>().where((value) => value.isNotEmpty).join(' ');
    if (json['shippingAddress'] is Map &&
        json['shippingAddress']['name'] != null &&
        json['shippingAddress']['name'].toString().isNotEmpty) {
      custName = json['shippingAddress']['name'].toString();
    } else if (json['billingAddress'] is Map &&
        json['billingAddress']['name'] != null &&
        json['billingAddress']['name'].toString().isNotEmpty) {
      custName = json['billingAddress']['name'].toString();
    } else if (json['customerName'] != null) {
      custName = json['customerName'].toString();
    } else if (json['customer'] is Map && json['customer']['name'] != null) {
      custName = json['customer']['name'].toString();
    }

    String custPhone = customer['phoneNumber'] ??
        shipping['phoneNumber'] ??
        json['phone'] ??
        json['customerPhone'] ??
        '';
    String? custEmail =
        customer['email'] ?? json['email'] ?? json['customerEmail'];

    String formatAddr(dynamic raw) {
      if (raw is String && raw.isNotEmpty) return raw;
      if (raw is Map) {
        final parts = [
          raw['addressLine1'] ?? raw['address1'] ?? raw['street'],
          raw['addressLine2'] ?? raw['address2'],
          raw['villageArea'],
          raw['district'],
          raw['city'],
          raw['state'] ?? raw['province'],
          raw['pincode'] ?? raw['zip'],
          raw['country']
        ].where((p) => p != null && p.toString().trim().isNotEmpty).toList();
        if (parts.isNotEmpty) return parts.join(', ');
      }
      return '';
    }

    String shipAddr = formatAddr(json['shippingAddress']);
    if (shipAddr.isEmpty && json['address'] != null) {
      shipAddr = json['address'].toString();
    }
    final billAddr = formatAddr(json['billingAddress']);

    double subTot = 0.0;
    if (json['subtotal'] != null) {
      subTot = (json['subtotal'] is num)
          ? (json['subtotal'] as num).toDouble()
          : (double.tryParse(json['subtotal']?.toString() ?? '0') ?? 0.0);
    }

    double disc = 0.0;
    if (json['discountAmount'] != null) {
      disc = (json['discountAmount'] is num)
          ? (json['discountAmount'] as num).toDouble()
          : (double.tryParse(json['discountAmount']?.toString() ?? '0') ?? 0.0);
    } else if (json['discount'] != null) {
      disc = (json['discount'] is num)
          ? (json['discount'] as num).toDouble()
          : (double.tryParse(json['discount']?.toString() ?? '0') ?? 0.0);
    }

    double delCharge = 0.0;
    if (json['shipping'] != null) {
      delCharge = (json['shipping'] is num)
          ? (json['shipping'] as num).toDouble()
          : (double.tryParse(json['shipping']?.toString() ?? '0') ?? 0.0);
    } else if (json['deliveryCharge'] != null) {
      delCharge = (json['deliveryCharge'] is num)
          ? (json['deliveryCharge'] as num).toDouble()
          : (double.tryParse(json['deliveryCharge']?.toString() ?? '0') ?? 0.0);
    }

    double totAmt = subTot;
    if (json['total'] != null) {
      totAmt = (json['total'] is num)
          ? (json['total'] as num).toDouble()
          : (double.tryParse(json['total']?.toString() ?? '0') ?? subTot);
    } else if (json['totalAmount'] != null) {
      totAmt = (json['totalAmount'] is num)
          ? (json['totalAmount'] as num).toDouble()
          : (double.tryParse(json['totalAmount']?.toString() ?? '0') ?? subTot);
    }

    final financial = json['financialSummary'] as Map? ?? const {};
    final payment = json['payment'] as Map? ?? const {};
    final couponMap = json['coupon'] as Map? ?? const {};
    List<Map<String, dynamic>> rows(dynamic value) => value is List
        ? value
            .whereType<Map>()
            .map((entry) => Map<String, dynamic>.from(entry))
            .toList()
        : const [];
    final fulfillmentsList = rows(json['fulfillments']);
    String cName = '';
    String awb = '';
    String cStatus = '';
    for (final f in fulfillmentsList.reversed) {
      if (cStatus.isEmpty) cStatus = (f['status'] ?? '').toString();
      final shipments = rows(f['shipments']);
      if (shipments.isNotEmpty) {
        final s = shipments.last;
        cName = (s['carrier'] ?? s['courierName'] ?? '').toString();
        awb = (s['trackingNumber'] ?? s['awbNumber'] ?? '').toString();
        cStatus = (s['status'] ?? cStatus).toString();
        break;
      }
    }

    String orderNum = json['orderNumber'] ?? json['name'] ?? '';
    String payMethod =
        (payment['paymentType'] ?? json['paymentMethod'] ?? '').toString();
    String payStatus = (json['adminPaymentStatus'] ??
            payment['status'] ??
            json['paymentStatus'] ??
            '')
        .toString();
    final advPaid = (payment['advanceAmountPaid'] as num?)?.toDouble() ??
        (payment['amountPaid'] as num?)?.toDouble() ??
        0.0;
    final remAmount = (payment['remainingAmount'] as num?)?.toDouble() ?? 0.0;

    final curTotal =
        (financial['currentOrderTotal'] as num?)?.toDouble() ?? totAmt;
    return OrderModel(
      id: json['_id'] ?? json['id']?.toString() ?? '',
      orderNumber: orderNum,
      customerId: (json['customerId'] ?? '').toString(),
      customerName: custName,
      customerPhone: custPhone,
      customerEmail: custEmail,
      shippingAddress: shipAddr,
      billingAddress: billAddr,
      shippingCity: (shipping['city'] ?? '').toString(),
      shippingVillageArea: (shipping['villageArea'] ?? '').toString(),
      shippingState:
          (shipping['state'] ?? shipping['province'] ?? '').toString(),
      shippingPincode:
          (shipping['pincode'] ?? shipping['zip'] ?? '').toString(),
      items: itemsList,
      subtotal:
          (financial['grossMerchandiseValue'] as num?)?.toDouble() ?? subTot,
      productSavingsTotal:
          (financial['productSavingsTotal'] as num?)?.toDouble() ?? 0.0,
      couponDiscountTotal:
          (financial['couponDiscountTotal'] as num?)?.toDouble() ?? disc,
      discount: (financial['discountTotal'] as num?)?.toDouble() ?? disc,
      taxTotal: (financial['taxTotal'] as num?)?.toDouble() ?? 0.0,
      deliveryCharge:
          (financial['deliveryCharges'] as num?)?.toDouble() ?? delCharge,
      codCharges: (financial['codCharges'] as num?)?.toDouble() ?? 0.0,
      providerDeliveryCost:
          (financial['providerDeliveryCost'] as num?)?.toDouble() ?? 0.0,
      providerCodCost:
          (financial['providerCodCost'] as num?)?.toDouble() ?? 0.0,
      cancelledAmount:
          (financial['cancelledAmount'] as num?)?.toDouble() ?? 0.0,
      refundedTotal: (financial['refundedTotal'] as num?)?.toDouble() ?? 0.0,
      manualRefundTotal:
          (financial['manualRefundTotal'] as num?)?.toDouble() ?? 0.0,
      originalOrderTotal:
          (financial['originalOrderTotal'] as num?)?.toDouble() ?? curTotal,
      totalAmount: curTotal,
      advanceAmountPaid: advPaid,
      onlineAmountCaptured:
          (financial['onlineAmountCaptured'] as num?)?.toDouble() ?? advPaid,
      codDue: (financial['codDue'] as num?)?.toDouble() ??
          (payment['codDue'] as num?)?.toDouble() ??
          0.0,
      remainingAmount: remAmount,
      paidPercentage: (payment['paidPercentage'] as num?)?.toDouble() ?? 0.0,
      couponCode: (couponMap['code'] ?? json['couponCode'] ?? '').toString(),
      notes: (json['notes'] ?? '').toString(),
      checkoutNote: (json['checkoutNote'] ?? '').toString(),
      fulfillments: fulfillmentsList,
      refunds: rows(payment['refunds']),
      transactions: rows(payment['transactions']),
      statusHistory: rows(json['statusHistory']),
      paymentMethod: payMethod,
      paymentStatus: payStatus,
      paymentProvider: (payment['provider'] ?? '').toString(),
      providerOrderId: (payment['providerOrderId'] ?? '').toString(),
      inventoryReservationStatus:
          (json['inventoryReservationStatus'] ?? '').toString(),
      courierName: cName,
      awbNumber: awb,
      courierStatus: cStatus,
      customerCancellationRequest: json['customerCancellationRequest'] is Map
          ? Map<String, dynamic>.from(json['customerCancellationRequest'] as Map)
          : null,
      customerReturnRequest: json['customerReturnRequest'] is Map
          ? Map<String, dynamic>.from(json['customerReturnRequest'] as Map)
          : null,
      customerType: (json['customerType'] ?? 'Customer').toString(),
      shopName: (json['shopName'] ?? '').toString(),
      assignedAgent: (json['assignedAgent'] ?? '').toString(),
      source: (json['source'] ?? 'Storefront').toString(),
      status: oStatus,
      adminOrderStatus: (json['adminOrderStatus'] ??
              json['overallStatus'] ??
              json['status'] ??
              'PENDING')
          .toString()
          .toUpperCase(),
      createdAt: (json['placedAt'] ?? json['createdAt']) != null
          ? (DateTime.tryParse(
                  (json['placedAt'] ?? json['createdAt']).toString()) ??
              DateTime.now())
          : DateTime.now(),
      deliveredAt: json['deliveredAt'] != null
          ? DateTime.tryParse(json['deliveredAt'])
          : null,
    );
  }

  OrderModel copyWith({
    String? id,
    String? orderNumber,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? shippingAddress,
    List<OrderItem>? items,
    double? subtotal,
    double? discount,
    double? deliveryCharge,
    double? totalAmount,
    String? paymentMethod,
    String? paymentStatus,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? deliveredAt,
  }) {
    return OrderModel(
      notes: notes,
      checkoutNote: checkoutNote,
      fulfillments: fulfillments,
      refunds: refunds,
      transactions: transactions,
      statusHistory: statusHistory,
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      customerId: customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerEmail: customerEmail ?? this.customerEmail,
      shippingAddress: shippingAddress ?? this.shippingAddress,
      billingAddress: billingAddress,
      shippingCity: shippingCity,
      shippingVillageArea: shippingVillageArea,
      shippingState: shippingState,
      shippingPincode: shippingPincode,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      taxTotal: taxTotal,
      deliveryCharge: deliveryCharge ?? this.deliveryCharge,
      codCharges: codCharges,
      cancelledAmount: cancelledAmount,
      refundedTotal: refundedTotal,
      originalOrderTotal: originalOrderTotal,
      totalAmount: totalAmount ?? this.totalAmount,
      advanceAmountPaid: advanceAmountPaid,
      onlineAmountCaptured: onlineAmountCaptured,
      codDue: codDue,
      remainingAmount: remainingAmount,
      paidPercentage: paidPercentage,
      couponCode: couponCode,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentProvider: paymentProvider,
      providerOrderId: providerOrderId,
      inventoryReservationStatus: inventoryReservationStatus,
      courierName: courierName,
      awbNumber: awbNumber,
      courierStatus: courierStatus,
      customerCancellationRequest: customerCancellationRequest,
      customerReturnRequest: customerReturnRequest,
      customerType: customerType,
      shopName: shopName,
      assignedAgent: assignedAgent,
      source: source,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      deliveredAt: deliveredAt ?? this.deliveredAt,
    );
  }
}
