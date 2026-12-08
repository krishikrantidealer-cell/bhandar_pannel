import 'package:equatable/equatable.dart';
import '../../models/dashboard_stats.dart';

enum DashboardStatus { initial, loading, success, failure }

class DashboardState extends Equatable {
  final DashboardStatus status;
  final DashboardStats stats;
  final String? errorMessage;
  final Map<String, String> filters;

  const DashboardState({
    this.status = DashboardStatus.initial,
    this.stats = const DashboardStats(),
    this.errorMessage,
    this.filters = const {},
  });

  bool get isLoading => status == DashboardStatus.loading;

  DashboardState copyWith({
    DashboardStatus? status,
    DashboardStats? stats,
    String? errorMessage,
    Map<String, String>? filters,
  }) {
    return DashboardState(
      status: status ?? this.status,
      stats: stats ?? this.stats,
      errorMessage: errorMessage,
      filters: filters ?? this.filters,
    );
  }

  @override
  List<Object?> get props => [status, stats, errorMessage, filters];
}
