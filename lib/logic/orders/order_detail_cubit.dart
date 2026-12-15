import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/bhandar_repository.dart';
import '../../models/order_model.dart';

typedef OrderDetailResource<T> = ({T data, bool loading, String? error});

class OrderDetailState {
  final OrderDetailResource<OrderModel?> order;
  final OrderDetailResource<Map<String, dynamic>> shipments;
  final OrderDetailResource<Map<String, dynamic>> shipmentCharges;
  final bool verified;

  const OrderDetailState({
    required this.order,
    this.shipments = (data: const {}, loading: false, error: null),
    this.shipmentCharges = (data: const {}, loading: false, error: null),
    this.verified = false,
  });

  OrderDetailState copyWith({
    OrderDetailResource<OrderModel?>? order,
    OrderDetailResource<Map<String, dynamic>>? shipments,
    OrderDetailResource<Map<String, dynamic>>? shipmentCharges,
    bool? verified,
  }) =>
      OrderDetailState(
        order: order ?? this.order,
        shipments: shipments ?? this.shipments,
        shipmentCharges: shipmentCharges ?? this.shipmentCharges,
        verified: verified ?? this.verified,
      );
}

class OrderDetailCubit extends Cubit<OrderDetailState> {
  OrderDetailCubit(this._repository, this.id, OrderModel? initial,
      {Stream<String>? refreshSignals})
      : super(OrderDetailState(
            order: (data: initial, loading: true, error: null))) {
    _refreshSubscription = refreshSignals?.listen((signal) {
      if (signal != 'orders.changed' && signal != 'session.reconnected') return;
      _debouncedRefresh?.cancel();
      _debouncedRefresh = Timer(const Duration(milliseconds: 500), load);
    });
  }

  final BhandarRepository _repository;
  final String id;
  int _generation = 0;
  String _shipmentChargeKey = '';
  int _chargeRequest = 0;
  StreamSubscription<String>? _refreshSubscription;
  Timer? _debouncedRefresh;

  @override
  Future<void> close() async {
    _debouncedRefresh?.cancel();
    await _refreshSubscription?.cancel();
    await super.close();
  }

  bool _current(int generation) => !isClosed && generation == _generation;

  Future<void> load() async {
    if (isClosed) return;
    final generation = ++_generation;
    emit(state.copyWith(
        order: (data: state.order.data, loading: true, error: null),
        verified: false,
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
      shipments: (data: state.shipments.data, loading: true, error: null),
    ));
    await _loadShipments(generation);
  }

  Future<void> _loadShipments(int generation) async {
    await _loadResource(
        generation,
        _repository.getOrderShipments,
        (resource) => emit(state.copyWith(shipments: resource)),
        state.shipments.data);
    if (_current(generation) && state.shipments.error == null) {
      unawaited(loadShipmentCharges(automatic: true));
    }
  }

  Future<void> loadShipmentCharges({bool automatic = false}) async {
    if (isClosed) return;
    final operations = state.shipments.data['operations'];
    final awbs = <String>{
      if (operations is List)
        for (final operation in operations.whereType<Map>())
          if (operation['provider'] == 'VELOCITY' &&
              operation['awbCode'] is String &&
              (operation['awbCode'] as String).trim().isNotEmpty)
            operation['awbCode'] as String,
    }.toList()
      ..sort();
    final key = awbs.join('\n');
    final changed = key != _shipmentChargeKey;
    if (!changed && (automatic || state.shipmentCharges.loading)) return;

    _shipmentChargeKey = key;
    final request = ++_chargeRequest;
    final previous =
        changed ? const <String, dynamic>{} : state.shipmentCharges.data;
    if (awbs.isEmpty) {
      emit(state.copyWith(
          shipmentCharges: (data: previous, loading: false, error: null)));
      return;
    }
    emit(state.copyWith(
        shipmentCharges: (data: previous, loading: true, error: null)));
    try {
      final data = await _repository.getOrderShipmentCharges(id);
      if (!isClosed && request == _chargeRequest) {
        emit(state.copyWith(
            shipmentCharges: (data: data, loading: false, error: null)));
      }
    } catch (error) {
      if (!isClosed && request == _chargeRequest) {
        emit(state.copyWith(shipmentCharges: (
          data: previous,
          loading: false,
          error: error.toString()
        )));
      }
    }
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
