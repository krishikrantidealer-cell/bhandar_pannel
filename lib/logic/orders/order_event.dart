import 'package:equatable/equatable.dart';
import '../../models/order_model.dart';

abstract class OrderEvent extends Equatable {
  const OrderEvent();

  @override
  List<Object?> get props => [];
}

class LoadOrders extends OrderEvent {
  final bool refresh;
  final int? page;
  final int? limit;
  final Map<String, String>? filters;
  const LoadOrders({this.refresh = false, this.page, this.limit, this.filters});

  @override
  List<Object?> get props => [refresh, page, limit, filters];
}

class SearchOrders extends OrderEvent {
  final String query;
  const SearchOrders(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterOrdersByStatus extends OrderEvent {
  final OrderStatus? status;
  const FilterOrdersByStatus(this.status);

  @override
  List<Object?> get props => [status];
}

class FilterOrdersByDisplayStatus extends OrderEvent {
  final String? status;
  const FilterOrdersByDisplayStatus(this.status);

  @override
  List<Object?> get props => [status];
}

class ClearOrderFilters extends OrderEvent {
  const ClearOrderFilters();
}


