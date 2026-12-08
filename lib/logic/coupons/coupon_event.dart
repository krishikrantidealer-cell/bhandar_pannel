import 'package:equatable/equatable.dart';

abstract class CouponEvent extends Equatable {
  const CouponEvent();

  @override
  List<Object?> get props => [];
}

class LoadCoupons extends CouponEvent {
  const LoadCoupons({this.page = 1, this.search = '', this.status});
  final int page;
  final String search;
  final String? status;

  @override
  List<Object?> get props => [page, search, status];
}
