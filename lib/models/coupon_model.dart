class CouponSummary {
  final int totalCoupons;
  final int activeCount;
  final int scheduledCount;
  final int inactiveCount;
  final int expiredCount;
  final int totalRedemptions;

  const CouponSummary({
    this.totalCoupons = 0,
    this.activeCount = 0,
    this.scheduledCount = 0,
    this.inactiveCount = 0,
    this.expiredCount = 0,
    this.totalRedemptions = 0,
  });

  factory CouponSummary.fromJson(Map<String, dynamic> json) => CouponSummary(
        totalCoupons: (json['totalCoupons'] as num?)?.toInt() ?? 0,
        activeCount: (json['activeCount'] as num?)?.toInt() ?? 0,
        scheduledCount: (json['scheduledCount'] as num?)?.toInt() ?? 0,
        inactiveCount: (json['inactiveCount'] as num?)?.toInt() ?? 0,
        expiredCount: (json['expiredCount'] as num?)?.toInt() ?? 0,
        totalRedemptions: (json['totalRedemptions'] as num?)?.toInt() ?? 0,
      );
}

class CouponModel {
  const CouponModel({
    required this.id,
    required this.code,
    required this.valueType,
    required this.value,
    required this.minimumPurchase,
    required this.status,
    required this.effectiveStatus,
    required this.startDate,
    required this.endDate,
    required this.timesUsed,
  });

  final String id;
  final String code;
  final String valueType;
  final double value;
  final double minimumPurchase;
  final String status;
  final String effectiveStatus;
  final DateTime startDate;
  final DateTime? endDate;
  final int timesUsed;

  factory CouponModel.fromJson(Map<String, dynamic> json) => CouponModel(
        id: (json['_id'] ?? '').toString(),
        code: (json['code'] ?? '').toString(),
        valueType: (json['valueType'] ?? 'PERCENTAGE').toString(),
        value: (json['value'] as num?)?.toDouble() ?? 0.0,
        minimumPurchase: (json['minimumPurchase'] as num?)?.toDouble() ?? 0.0,
        status: (json['status'] ?? 'ACTIVE').toString(),
        effectiveStatus:
            (json['effectiveStatus'] ?? json['status'] ?? 'ACTIVE').toString(),
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: json['endDate'] == null
            ? null
            : DateTime.parse(json['endDate'] as String),
        timesUsed: (json['timesUsed'] as num?)?.toInt() ?? 0,
      );
}
