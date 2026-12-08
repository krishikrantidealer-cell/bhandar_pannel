import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/bhandar_repository.dart';

enum CustomerDirectoryStatus { initial, loading, refreshing, success, failure }

class CustomerDirectoryState {
  final int page, pages, total;
  final List<Map<String, dynamic>> rows;
  final Map<String, dynamic> summary;
  final CustomerDirectoryStatus status;
  final String? errorMessage;

  const CustomerDirectoryState({
    this.page = 1,
    this.pages = 1,
    this.total = 0,
    this.rows = const [],
    this.summary = const {},
    this.status = CustomerDirectoryStatus.initial,
    this.errorMessage,
  });

  bool get loading =>
      status == CustomerDirectoryStatus.loading ||
      status == CustomerDirectoryStatus.refreshing;
}

class CustomerDirectoryCubit extends Cubit<CustomerDirectoryState> {
  CustomerDirectoryCubit(this._repository, {Stream<String>? refreshSignals})
      : super(const CustomerDirectoryState()) {
    _refreshSubscription = refreshSignals?.listen((signal) {
      if (isClosed ||
          (signal != 'customers.changed' && signal != 'session.reconnected')) {
        return;
      }
      _refreshPending = true;
      _scheduleRefresh();
    });
  }

  final BhandarRepository _repository;
  int _generation = 0;
  StreamSubscription<String>? _refreshSubscription;
  Timer? _refreshDebounce;
  bool _refreshPending = false;
  bool _requestInFlight = false;
  String _search = '';
  int? _limit;
  String? _accountStatus;
  bool? _isPhoneVerified;

  void _scheduleRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 500), () {
      if (isClosed) return;
      if (_requestInFlight) {
        _scheduleRefresh();
        return;
      }
      _refreshPending = false;
      unawaited(load(state.page,
          search: _search,
          limit: _limit,
          accountStatus: _accountStatus,
          isPhoneVerified: _isPhoneVerified));
    });
  }

  @override
  Future<void> close() async {
    _refreshPending = false;
    _refreshDebounce?.cancel();
    await _refreshSubscription?.cancel();
    return super.close();
  }

  Future<void> load(
    int page, {
    String search = '',
    int? limit,
    String? accountStatus,
    bool? isPhoneVerified,
  }) async {
    if (isClosed) return;
    _search = search;
    _limit = limit;
    _accountStatus = accountStatus;
    _isPhoneVerified = isPhoneVerified;
    final generation = ++_generation;
    _requestInFlight = true;
    final previous = state;
    final hasRows = previous.rows.isNotEmpty || previous.total > 0;
    emit(CustomerDirectoryState(
        page: page,
        pages: previous.pages,
        total: previous.total,
        rows: previous.rows,
        summary: previous.summary,
        status: hasRows
            ? CustomerDirectoryStatus.refreshing
            : CustomerDirectoryStatus.loading));
    try {
      final result = await _repository.getCustomers(page, search,
          limit: limit,
          accountStatus: accountStatus,
          isPhoneVerified: isPhoneVerified);
      if (isClosed || generation != _generation) return;
      emit(CustomerDirectoryState(
          page: page,
          pages: result.pages < 1 ? 1 : result.pages,
          total: result.total,
          rows: List.unmodifiable(result.rows),
          summary: Map.unmodifiable(result.summary),
          status: CustomerDirectoryStatus.success));
    } catch (error) {
      if (isClosed || generation != _generation) return;
      emit(CustomerDirectoryState(
          page: page,
          pages: previous.pages,
          total: previous.total,
          rows: previous.rows,
          summary: previous.summary,
          status: CustomerDirectoryStatus.failure,
          errorMessage: error.toString().replaceFirst('Exception: ', '')));
    } finally {
      if (generation == _generation) _requestInFlight = false;
      if (_refreshPending && !isClosed) _scheduleRefresh();
    }
  }
}
