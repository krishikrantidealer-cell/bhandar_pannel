import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/bhandar_repository.dart';
import '../../models/order_model.dart';

typedef OrderDetailResource<T> = ({T data, bool loading, String? error});

class OrderDetailState {
  final OrderDetailResource<OrderModel?> order;
  final OrderDetailResource<Map<String, dynamic>> cases;
  final OrderDetailResource<Map<String, dynamic>> shipments;
  final bool verified;

  const OrderDetailState({
    required this.order,
    this.cases = (data: const {}, loading: false, error: null),
    this.shipments = (data: const {}, loading: false, error: null),
    this.verified = false,
  });

  OrderDetailState copyWith({
    OrderDetailResource<OrderModel?>? order,
    OrderDetailResource<Map<String, dynamic>>? cases,
    OrderDetailResource<Map<String, dynamic>>? shipments,
    bool? verified,
  }) =>
      OrderDetailState(
        order: order ?? this.order,
        cases: cases ?? this.cases,
        shipments: shipments ?? this.shipments,
        verified: verified ?? this.verified,
      );
}

class OrderDetailCubit extends Cubit<OrderDetailState> {
  OrderDetailCubit(this._repository, this.id, OrderModel? initial)
      : super(OrderDetailState(
            order: (data: initial, loading: true, error: null)));

  final BhandarRepository _repository;
  final String id;
  int _generation = 0;

  bool _current(int generation) => !isClosed && generation == _generation;

  Future<void> load() async {
    if (isClosed) return;
    final generation = ++_generation;
    emit(state.copyWith(
        order: (data: state.order.data, loading: true, error: null),
        verified: false,
        cases: (data: state.cases.data, loading: false, error: null),
        shipments: (data: state.shipments.data, loading: false, error: null)));
    try {
      final order = await _repository.getOrder(id);
      if (!_current(generation)) return;
      emit(state.copyWith(
          order: (data: order, loading: false, error: null), verified: true));
      await _loadRelated(generation);
    } catch (error) {
      if (!_current(generation)) return;
      emit(state.copyWith(order: (
        data: state.order.data,
        loading: false,
        error: error.toString()
      )));
    }
  }

  Future<void> applyOrder(OrderModel order) async {
    if (isClosed || order.id != id) return;
    final generation = ++_generation;
    emit(state.copyWith(
        order: (data: order, loading: false, error: null), verified: true));
    await _loadRelated(generation);
  }

  Future<void> _loadRelated(int generation) async {
    emit(state.copyWith(
      cases: (data: state.cases.data, loading: true, error: null),
      shipments: (data: state.shipments.data, loading: true, error: null),
    ));
    await Future.wait([
      _loadResource(
          generation,
          _repository.getOrderCasesAndLedger,
          (resource) => emit(state.copyWith(cases: resource)),
          state.cases.data),
      _loadResource(
          generation,
          _repository.getOrderShipments,
          (resource) => emit(state.copyWith(shipments: resource)),
          state.shipments.data),
    ]);
  }

  Future<void> _loadResource(
      int generation,
      Future<Map<String, dynamic>> Function(String) fetch,
      void Function(OrderDetailResource<Map<String, dynamic>>) publish,
      Map<String, dynamic> previous) async {
    try {
      final data = await fetch(id);
      if (_current(generation)) {
        publish((data: data, loading: false, error: null));
      }
    } catch (error) {
      if (_current(generation)) {
        publish((data: previous, loading: false, error: error.toString()));
      }
    }
  }
}
