import 'package:equatable/equatable.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class LoadDashboardData extends DashboardEvent {
  final Map<String, String>? filters;
  const LoadDashboardData({this.filters});
  @override
  List<Object?> get props => [filters];
}

class ResetDashboardData extends DashboardEvent {
  const ResetDashboardData();
}
