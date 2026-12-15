import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../models/order_model.dart';
import 'order_event.dart';
import 'order_state.dart';

class OrderBloc extends Bloc<OrderEvent, OrderState> {
  final BhandarRepository repository;
  int _request = 0;
  StreamSubscription<String>? _refreshSubscription;
  Timer? _refreshDebounce;
  bool _refreshPending = false;

  OrderBloc({
    required this.repository,
    Stream<String>? refreshSignals,
  }) : super(const OrderState()) {
    on<LoadOrders>(_load);
    on<SearchOrders>((event, emit) {
      return _load(const LoadOrders(), emit,
          criteria: state.copyWith(searchQuery: event.query, page: 1));
    });
    on<FilterOrdersByStatus>((event, emit) {
      return _load(const LoadOrders(), emit,
          criteria: state.copyWith(
              statusFilter: () => null,
              displayStatusFilter: () => event.status?.monitoringApiValue,
              page: 1));
    });
    on<FilterOrdersByDisplayStatus>((event, emit) {
      return _load(const LoadOrders(), emit,
          criteria: state.copyWith(
              statusFilter: () => null,
              displayStatusFilter: () => event.status,
              page: 1));
    });
    on<ClearOrderFilters>((event, emit) {
      return _load(
        const LoadOrders(page: 1, filters: {}),
        emit,
        criteria: state.copyWith(
          searchQuery: '',
          statusFilter: () => null,
          displayStatusFilter: () => null,
          filters: const {},
          page: 1,
        ),
      );
    });
    _refreshSubscription = refreshSignals?.listen((signal) {
      if (isClosed ||
          (signal != 'orders.changed' && signal != 'session.reconnected')) {
        return;
      }
      _refreshPending = true;
      _scheduleRefresh();
    });
    add(const LoadOrders());
  }

  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 500), () {
      if (isClosed || state.isLoading || state.isRefreshing) return;
      _refreshPending = false;
      add(const LoadOrders(refresh: true));
    });
  }

  @override
  Future<void> close() async {
    _refreshPending = false;
    _refreshDebounce?.cancel();
    final subscriptionClosed = _refreshSubscription?.cancel();
    final blocClosed = super.close();
    await subscriptionClosed;
    await blocClosed;
  }

  Future<void> _load(LoadOrders event, Emitter<OrderState> emit,
      {OrderState? criteria}) async {
    final request = ++_request;
    final selection = criteria ?? state;
    final page = event.page ?? selection.page;
    final limit = event.limit ?? selection.limit;
    final filters =
        Map<String, String>.unmodifiable(event.filters ?? selection.filters);
    final search = selection.searchQuery;
    final status = selection.statusFilter;
    final displayStatus = selection.displayStatusFilter;
    final effectiveFilters = <String, String>{
      ...filters,
      if (status != null) 'orderStatus': status.monitoringApiValue,
      if (displayStatus != null && displayStatus.isNotEmpty)
        'orderStatus': displayStatus,
    };
    final keepResults = event.refresh &&
        !state.isLoading &&
        page == state.page &&
        limit == state.limit &&
        event.filters == null;
    emit(selection.copyWith(
      status: keepResults ? state.status : OrderStateStatus.loading,
      isRefreshing: event.refresh,
      clearSummary: !keepResults,
      page: page,
      limit: limit,
      filters: filters,
      clearError: true,
    ));
    try {
      var result = await repository.getOrders(
          page: page,
          limit: limit,
          search: search,
          status: status,
          filters: effectiveFilters);
      if (request != _request || emit.isDone) return;
      var resolvedPage = page;
      if (page > 1 && page > result.pages) {
        resolvedPage = result.pages == 0 ? 1 : result.pages;
        result = await repository.getOrders(
            page: resolvedPage,
            limit: limit,
            search: search,
            status: status,
            filters: effectiveFilters);
        if (request != _request || emit.isDone) return;
      }
      emit(state.copyWith(
          status: OrderStateStatus.success,
          orders: result.orders,
          page: resolvedPage,
          total: result.total,
          pages: result.pages,
          summary: result.summary,
          clearSummary: result.summary == null,
          isRefreshing: false));
    } catch (error) {
      if (request != _request || emit.isDone) return;
      emit(state.copyWith(
          status: OrderStateStatus.failure,
          orders: keepResults ? null : const [],
          total: keepResults ? null : 0,
          pages: keepResults ? null : 0,
          clearSummary: !keepResults,
          errorMessage: error.toString(),
          isRefreshing: false));
    } finally {
      if (request == _request && _refreshPending && !isClosed) {
        _scheduleRefresh();
      }
    }
  }
}
