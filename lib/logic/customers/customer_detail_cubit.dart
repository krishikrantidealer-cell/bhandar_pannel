import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/bhandar_repository.dart';

typedef CustomerOrdersPage = ({
  List<Map<String, dynamic>> rows,
  int pages,
  int total,
  Map<String, dynamic> summary,
});

typedef CustomerDetailLoad<T> = ({T? data, bool loading, String? error});

class CustomerDetailState {
  final CustomerDetailLoad<Map<String, dynamic>> profile;
  final CustomerDetailLoad<CustomerOrdersPage> orders;
  final int page;

  const CustomerDetailState({
    this.profile = (data: null, loading: true, error: null),
    this.orders = (data: null, loading: true, error: null),
    this.page = 1,
  });

  CustomerDetailState copyWith({
    CustomerDetailLoad<Map<String, dynamic>>? profile,
    CustomerDetailLoad<CustomerOrdersPage>? orders,
    int? page,
  }) =>
      CustomerDetailState(
        profile: profile ?? this.profile,
        orders: orders ?? this.orders,
        page: page ?? this.page,
      );
}

class CustomerDetailCubit extends Cubit<CustomerDetailState> {
  CustomerDetailCubit(this._repository, this.id)
      : super(const CustomerDetailState());

  final BhandarRepository _repository;
  final String id;
  int _profileGeneration = 0;
  int _ordersGeneration = 0;

  Future<void> loadProfile() async {
    if (isClosed) return;
    final generation = ++_profileGeneration;
    emit(state.copyWith(
        profile: (data: state.profile.data, loading: true, error: null)));
    try {
      final data = await _repository.getCustomer(id);
      if (isClosed || generation != _profileGeneration) return;
      applyProfile(data);
    } catch (error) {
      if (isClosed || generation != _profileGeneration) return;
      emit(state.copyWith(profile: (
        data: state.profile.data,
        loading: false,
        error: error.toString().replaceFirst('Exception: ', '')
      )));
    }
  }

  void applyProfile(Map<String, dynamic> data) {
    if (isClosed) return;
    _profileGeneration++;
    emit(state.copyWith(
        profile: (data: Map.unmodifiable(data), loading: false, error: null)));
  }

  Future<void> loadOrders(int page) async {
    if (isClosed) return;
    final generation = ++_ordersGeneration;
    emit(state.copyWith(
        orders: (data: state.orders.data, loading: true, error: null),
        page: page));
    try {
      final data = await _repository.getCustomerOrders(id, page);
      if (isClosed || generation != _ordersGeneration) return;
      emit(state.copyWith(orders: (data: data, loading: false, error: null)));
    } catch (error) {
      if (isClosed || generation != _ordersGeneration) return;
      emit(state.copyWith(orders: (
        data: state.orders.data,
        loading: false,
        error: error.toString().replaceFirst('Exception: ', '')
      )));
    }
  }
}
