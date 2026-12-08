import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final BhandarRepository repository;
  int _requestId = 0;
  StreamSubscription<String>? _refreshSub;
  Timer? _refreshDebounce;
  bool _refreshPending = false;

  DashboardBloc({
    required this.repository,
    Stream<String>? refreshSignals,
  }) : super(const DashboardState()) {
    on<LoadDashboardData>(_onLoadDashboardData);
    on<ResetDashboardData>(_onResetDashboardData);

    if (refreshSignals != null) {
      _refreshSub = refreshSignals.listen((signal) {
        if (isClosed ||
            (signal != 'dashboard.changed' &&
                signal != 'session.reconnected')) {
          return;
        }
        _refreshPending = true;
        _scheduleDashboardRefresh();
      });
    }

    add(const LoadDashboardData());
  }

  void _scheduleDashboardRefresh() {
    _refreshDebounce?.cancel();
    _refreshDebounce = Timer(const Duration(milliseconds: 500), () {
      if (isClosed) return;
      if (state.status == DashboardStatus.loading) {
        return;
      }
      _refreshPending = false;
      add(const LoadDashboardData());
    });
  }

  @override
  Future<void> close() async {
    _refreshDebounce?.cancel();
    final subscriptionClosed = _refreshSub?.cancel();
    final blocClosed = super.close();
    await subscriptionClosed;
    await blocClosed;
  }

  void _onResetDashboardData(
      ResetDashboardData event, Emitter<DashboardState> emit) {
    _requestId++;
    emit(const DashboardState());
  }

  Future<void> _onLoadDashboardData(
      LoadDashboardData event, Emitter<DashboardState> emit) async {
    final requestId = ++_requestId;
    final filters =
        Map<String, String>.unmodifiable(event.filters ?? state.filters);
    emit(state.copyWith(status: DashboardStatus.loading, filters: filters));
    try {
      final stats = await repository.getDashboardStats(filters: filters);
      if (requestId != _requestId || emit.isDone) return;

      emit(state.copyWith(
        status: DashboardStatus.success,
        stats: stats,
      ));
    } catch (e) {
      if (requestId != _requestId || emit.isDone) return;
      emit(state.copyWith(
          status: DashboardStatus.failure, errorMessage: e.toString()));
    } finally {
      if (_refreshPending &&
          !isClosed &&
          state.status != DashboardStatus.loading) {
        _scheduleDashboardRefresh();
      }
    }
  }
}
