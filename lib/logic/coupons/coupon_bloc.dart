import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'coupon_event.dart';
import 'coupon_state.dart';

class CouponBloc extends Bloc<CouponEvent, CouponState> {
  CouponBloc({required this.repository}) : super(const CouponState()) {
    on<LoadCoupons>(_load);
  }

  final BhandarRepository repository;
  int _generation = 0;

  Future<void> _load(LoadCoupons event, Emitter<CouponState> emit) async {
    final generation = ++_generation;
    emit(const CouponState(status: CouponStateStatus.loading));
    try {
      final result = await repository.getCoupons(
        page: event.page, search: event.search, status: event.status,
      );
      if (generation != _generation || emit.isDone) return;
      if (event.page > 1 && event.page > result.pages) {
        add(LoadCoupons(page: result.pages == 0 ? 1 : result.pages,
          search: event.search, status: event.status));
        return;
      }
      emit(CouponState(
        status: CouponStateStatus.success,
        coupons: result.coupons,
        page: event.page,
        pages: result.pages,
        total: result.total,
        summary: result.summary,
      ));
    } catch (error) {
      if (generation != _generation || emit.isDone) return;
      emit(CouponState(status: CouponStateStatus.failure,
        page: event.page, errorMessage: error.toString()));
    }
  }
}
