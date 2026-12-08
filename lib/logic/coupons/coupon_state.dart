import 'package:equatable/equatable.dart';
import '../../models/coupon_model.dart';

enum CouponStateStatus { initial, loading, success, failure }

class CouponState extends Equatable {
  final CouponStateStatus status;
  final List<CouponModel> coupons;
  final String? errorMessage;
  final int page;
  final int pages;
  final int total;
  final CouponSummary? summary;

  const CouponState({
    this.status = CouponStateStatus.initial,
    this.coupons = const [],
    this.errorMessage,
    this.page = 1,
    this.pages = 0,
    this.total = 0,
    this.summary,
  });

  @override
  List<Object?> get props =>
      [status, coupons, errorMessage, page, pages, total, summary];
}
