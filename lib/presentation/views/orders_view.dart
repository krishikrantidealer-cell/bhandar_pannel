import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/utils/export_helper.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../logic/orders/order_bloc.dart';
import '../../logic/orders/order_event.dart';
import '../../logic/orders/order_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/order_model.dart';
import '../widgets/custom_table.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/dashboard/dashboard_charts.dart';
import '../widgets/dashboard/dashboard_components.dart';
import '../widgets/image_preview.dart';

class OrdersView extends StatefulWidget {
  final String? initialStatusFilter;

  const OrdersView({super.key, this.initialStatusFilter});

  @override
  State<OrdersView> createState() => _OrdersViewState();
}

class _OrdersViewState extends State<OrdersView> {
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  Timer? _searchDebounce;
  final TextEditingController _searchController = TextEditingController();
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _syncStatusFilterFromRoute();
  }

  @override
  void didUpdateWidget(covariant OrdersView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatusFilter != widget.initialStatusFilter) {
      _syncStatusFilterFromRoute();
    }
  }

  void _syncStatusFilterFromRoute() {
    final raw = widget.initialStatusFilter?.trim().toUpperCase() ?? '';
    final String? parsed = switch (raw) {
      '' => null,
      'PENDING' => 'PENDING',
      'PROCESSING' || 'CONFIRMED' => 'PROCESSING',
      'SHIPPED' => 'SHIPPED',
      'OUT_FOR_DELIVERY' => 'OUT_FOR_DELIVERY',
      'DELIVERED' => 'DELIVERED',
      'CANCELLED' => 'CANCELLED',
      'RTO' || 'RTO_IN_TRANSIT' => 'RTO',
      _ => null,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<OrderBloc>();
      if (bloc.state.displayStatusFilter != parsed) {
        bloc.add(FilterOrdersByDisplayStatus(parsed));
      }
    });
  }

  DateTime _nowIst() =>
      DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));

  String _isoDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _activeDatePreset(OrderState state) {
    final fromStr = state.filters['from'];
    final toStr = state.filters['to'];
    if (fromStr == null || fromStr.isEmpty || toStr == null || toStr.isEmpty) {
      return 'all';
    }
    final nowIst = _nowIst();
    final today = DateTime(nowIst.year, nowIst.month, nowIst.day);
    final todayStr = _isoDate(today);
    final weekStr = _isoDate(today.subtract(const Duration(days: 6)));
    final month30Str = _isoDate(today.subtract(const Duration(days: 29)));
    if (fromStr == weekStr && toStr == todayStr) return '7d';
    if (fromStr == month30Str && toStr == todayStr) return '30d';
    return 'custom';
  }

  int? _activeMonth(OrderState state) {
    final preset = _activeDatePreset(state);
    if (preset == '7d' || preset == '30d') return null;
    final fromStr = state.filters['from'];
    final toStr = state.filters['to'];
    if (fromStr == null || toStr == null) return null;
    final from = DateTime.tryParse(fromStr);
    final to = DateTime.tryParse(toStr);
    if (from == null || to == null) return null;
    final nowIst = _nowIst();
    if (from.year != nowIst.year || from.day != 1) return null;
    final monthEnd = DateTime(nowIst.year, from.month + 1, 0);
    final todayIst = DateTime(nowIst.year, nowIst.month, nowIst.day);
    final expectedEnd = monthEnd.isAfter(todayIst) ? todayIst : monthEnd;
    if (to.year == expectedEnd.year &&
        to.month == expectedEnd.month &&
        to.day == expectedEnd.day) {
      return from.month;
    }
    return null;
  }

  void _applyDatePreset(OrderState state, String preset) {
    final next = Map<String, String>.of(state.filters);
    if (preset == 'all') {
      next.remove('from');
      next.remove('to');
    } else {
      final nowIst = _nowIst();
      final today = DateTime(nowIst.year, nowIst.month, nowIst.day);
      final days = preset == '7d' ? 6 : 29;
      next['from'] = _isoDate(today.subtract(Duration(days: days)));
      next['to'] = _isoDate(today);
    }
    context.read<OrderBloc>().add(LoadOrders(page: 1, filters: next));
  }

  void _applyMonthFilter(OrderState state, int month) {
    final active = _activeMonth(state);
    if (active == month) {
      _applyDatePreset(state, 'all');
      return;
    }
    final nowIst = _nowIst();
    final todayIst = DateTime(nowIst.year, nowIst.month, nowIst.day);
    final start = DateTime(nowIst.year, month, 1);
    final monthEnd = DateTime(nowIst.year, month + 1, 0);
    final end = monthEnd.isAfter(todayIst) ? todayIst : monthEnd;
    final next = Map<String, String>.of(state.filters)
      ..['from'] = _isoDate(start)
      ..['to'] = _isoDate(end);
    context.read<OrderBloc>().add(LoadOrders(page: 1, filters: next));
  }

  Future<void> _pickCustomDateRange(OrderState state) async {
    final existingFrom = DateTime.tryParse(state.filters['from'] ?? '');
    final existingTo = DateTime.tryParse(state.filters['to'] ?? '');
    final picked = await showDashboardDateRangeDialog(
      context,
      initialRange: existingFrom != null &&
              existingTo != null &&
              !existingFrom.isAfter(existingTo)
          ? DateTimeRange(start: existingFrom, end: existingTo)
          : null,
    );
    if (picked == null || !mounted) return;
    final next = Map<String, String>.of(state.filters)
      ..['from'] = _isoDate(picked.start)
      ..['to'] = _isoDate(picked.end);
    context.read<OrderBloc>().add(LoadOrders(page: 1, filters: next));
  }

  void _updateFilter(OrderState state, String key, String? value) {
    final next = Map<String, String>.of(state.filters);
    if (value == null || value.isEmpty) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    context.read<OrderBloc>().add(LoadOrders(page: 1, filters: next));
  }

  void _clearAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    context.read<OrderBloc>().add(const ClearOrderFilters());
    if ((widget.initialStatusFilter ?? '').isNotEmpty) {
      context.go('/orders');
    }
  }

  Future<void> _exportOrdersToCsv(OrderState state) async {
    if (_isExporting || state.total == 0) return;
    setState(() => _isExporting = true);
    try {
      final repo = context.read<BhandarRepository>();
      final ordersToExport = await repo.exportOrders(
        search: state.searchQuery,
        status: state.statusFilter,
        filters: state.filters,
      );
      if (!mounted) return;
      if (ordersToExport.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No matching orders to export.')),
        );
        return;
      }

      const headers = [
        'Order ID',
        'Placed At (IST)',
        'Customer Name',
        'Shop Name',
        'Phone Number',
        'Customer Type',
        'Order Status',
        'Payment Status',
        'Payment Method',
        'Total Amount (₹)',
        'Advance Amount (₹)',
        'Remaining Amount (₹)',
        'Discount (₹)',
        'Coupon Code',
        'Items Count',
        'Products Summary',
        'City / Tehsil',
        'Village / Area',
        'State',
        'Pincode',
        'Courier Name',
        'AWB Number',
        'Courier Status',
        'Assigned Agent',
        'Source',
      ];

      final buffer = StringBuffer();
      buffer.writeln(
        headers.map((h) => '"${h.replaceAll('"', '""')}"').join(','),
      );

      for (final order in ordersToExport) {
        final itemsSummary =
            order.items.map((i) => '${i.title} (${i.quantity}x)').join('; ');
        final placedDate = DateFormat('yyyy-MM-dd HH:mm')
            .format(AppFormatters.indiaTime(order.createdAt));
        final row = [
          order.orderNumber,
          placedDate,
          order.customerName,
          order.shopName,
          order.customerPhone,
          order.customerType,
          order.adminOrderStatusLabel,
          order.paymentStatusLabel,
          order.paymentMethodLabel,
          order.totalAmount.toStringAsFixed(2),
          order.advanceAmountPaid.toStringAsFixed(2),
          order.remainingAmount.toStringAsFixed(2),
          order.discount.toStringAsFixed(2),
          order.couponCode,
          order.items.length.toString(),
          itemsSummary,
          order.shippingCity,
          order.shippingVillageArea,
          order.shippingState,
          order.shippingPincode,
          order.courierName,
          order.awbNumber,
          order.courierStatus,
          order.assignedAgent,
          order.source,
        ];
        buffer.writeln(
          row.map((v) => '"${v.replaceAll('"', '""')}"').join(','),
        );
      }

      final fileName =
          'orders_export_${DateFormat('yyyyMMdd_HHmm').format(DateTime.now())}.csv';
      downloadCsv(buffer.toString(), fileName);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF008069),
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              const Icon(Icons.download_done_rounded,
                  color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                '${ordersToExport.length} orders exported to CSV!',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export orders: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _navigateToOrderDetails(BuildContext context, OrderModel order) {
    context.push('/orders/${order.id}', extra: order);
  }

  Widget _buildCompactOrders(
    BuildContext context,
    List<OrderModel> orders,
    OrderState state,
  ) {
    if (state.isLoading && orders.isEmpty) {
      return Shimmer(
        child: Column(
          children: List.generate(
            4,
            (_) => const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: SkeletonBox(
                width: double.infinity,
                height: 112,
                borderRadius: 12,
              ),
            ),
          ),
        ),
      );
    }
    if (orders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('No orders found matching your criteria')),
      );
    }
    final theme = Theme.of(context);
    return Column(
      children: [
        if (state.isRefreshing) const LinearProgressIndicator(),
        for (final order in orders)
          Card(
            child: InkWell(
              onTap: () => _navigateToOrderDetails(context, order),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(order.orderNumber,
                              style: theme.textTheme.titleSmall),
                          Text(order.customerName),
                          if (order.customerPhone.isNotEmpty)
                            Text(order.customerPhone),
                          Text(
                              AppFormatters.formatOrderTimestamp(
                                  order.createdAt),
                              style: theme.textTheme.bodySmall),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _buildOrderStatus(order),
                              Text(_orderAmountLabel(order)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Payment: ${order.paymentMethodLabel}'
                            ' · ${order.paymentStatusLabel}',
                          ),
                          Text(
                            'Fulfillment: ${order.courierStatus.isEmpty ? 'Not created' : order.courierStatus}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _orderAmountLabel(OrderModel order) {
    if (order.status != OrderStatus.cancelled) {
      return AppFormatters.formatCurrency(order.totalAmount);
    }
    return 'Original: ${AppFormatters.formatCurrency(order.originalOrderTotal)}'
        ' · Due: ${AppFormatters.formatCurrency(order.totalAmount)}';
  }

  Widget _buildOrderStatus(OrderModel order) {
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        _buildStatusBadge(order.status,
            label: 'Order: ${order.adminOrderStatusLabel}'),
        if (order.courierStatus == 'CANCELLED')
          _buildStatusBadge(OrderStatus.cancelled, label: 'Shipment cancelled'),
      ],
    );
  }

  Widget _buildStatusBadge(OrderStatus status, {String? label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: status.badgeBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: status.badgeFg.withValues(alpha: 0.25),
          width: 0.8,
        ),
      ),
      child: Text(
        label ?? status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: status.badgeFg,
        ),
      ),
    );
  }

  Widget _buildFilterDropdown({
    required String value,
    required List<({String value, String label})> options,
    required ValueChanged<String?> onChanged,
    required bool isDark,
    double width = 165,
  }) {
    final validValue = options.any((o) => o.value == value) ? value : '';
    return SizedBox(
      width: width,
      height: 38,
      child: DropdownButtonFormField<String>(
        initialValue: validValue,
        isExpanded: true,
        isDense: true,
        dropdownColor: isDark ? const Color(0xFF141A17) : Colors.white,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: isDark ? const Color(0xFF222C27) : const Color(0xFFCBD5E1),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(
              color: isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
            ),
          ),
        ),
        items: options
            .map((o) => DropdownMenuItem(
                  value: o.value,
                  child: Text(o.label, overflow: TextOverflow.ellipsis),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildDatePill({
    required String label,
    required bool selected,
    required Color primaryColor,
    required bool isDark,
    required VoidCallback onTap,
    IconData? icon,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? primaryColor.withValues(alpha: isDark ? 0.24 : 0.12)
              : (isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? primaryColor
                : (isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0)),
            width: selected ? 1.2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13.5,
                color: selected
                    ? primaryColor
                    : (isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B)),
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected
                    ? (isDark ? Colors.white : primaryColor)
                    : (isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF475569)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        final primaryColor = themeState.currentPalette.primary;

        return BlocBuilder<OrderBloc, OrderState>(
          builder: (context, orderState) {
            final totalItems = orderState.total;
            final totalPages = orderState.pages.clamp(1, 1000);
            final safeCurrentPage = orderState.page;
            final startIndex = (safeCurrentPage - 1) * orderState.limit;
            final pagedOrders =
                orderState.isLoading ? <OrderModel>[] : orderState.orders;
            final endIndex = startIndex + pagedOrders.length;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Header & Actions Row ──────────────────────────────────
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 760;
                      final titleBlock = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Order Management',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  color: isDark
                                      ? const Color(0xFFF8FAFC)
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${orderState.total} Matching',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Real-time customer sales, automated order fulfillment tracking, and CSV reporting',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      );

                      final actions = Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ElevatedButton.icon(
                            onPressed: _isExporting || orderState.total == 0
                                ? null
                                : () => _exportOrdersToCsv(orderState),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16834B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            icon: _isExporting
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.file_download_outlined,
                                    size: 16),
                            label: Text(
                              _isExporting
                                  ? 'Exporting...'
                                  : 'Export Orders (${orderState.total})',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed:
                                orderState.isLoading || orderState.isRefreshing
                                    ? null
                                    : () => context
                                        .read<OrderBloc>()
                                        .add(const LoadOrders(refresh: true)),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            icon: orderState.isRefreshing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 16),
                            label: Text(
                              orderState.isRefreshing
                                  ? 'Refreshing...'
                                  : 'Refresh',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      );

                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            titleBlock,
                            const SizedBox(height: 10),
                            actions,
                          ],
                        );
                      }
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: titleBlock),
                          const SizedBox(width: 12),
                          actions,
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 14),

                  // ── KPI Summary Cards ─────────────────────────────────────
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      const gap = 12.0;
                      final cards = [
                        DashboardMetric(
                          label: 'Matching orders',
                          value: AppFormatters.formatNumber(orderState.total),
                          detail: 'Current filters',
                          icon: Icons.receipt_long_rounded,
                          color: const Color(0xFF10B981),
                          selected: orderState.displayStatusFilter == null,
                          onTap: () => context
                              .read<OrderBloc>()
                              .add(const FilterOrdersByDisplayStatus(null)),
                        ),
                        DashboardMetric(
                          label: 'Order value',
                          value: AppFormatters.formatCompactCurrency(
                              orderState.summaryTotalValue),
                          detail: 'All matching orders',
                          icon: Icons.currency_rupee_rounded,
                          color: const Color(0xFF10B981),
                          onTap: () => context
                              .read<OrderBloc>()
                              .add(const FilterOrdersByDisplayStatus(null)),
                        ),
                        DashboardMetric(
                          label: 'Pending / processing',
                          value: AppFormatters.formatNumber(
                              orderState.summaryPendingCount +
                                  orderState.summaryConfirmedCount),
                          detail: 'Awaiting dispatch team',
                          icon: Icons.pending_actions_rounded,
                          color: const Color(0xFFF59E0B),
                          selected: orderState.displayStatusFilter ==
                                  'PENDING' ||
                              orderState.displayStatusFilter == 'PROCESSING',
                          onTap: () {
                            final target = orderState.summaryPendingCount > 0
                                ? 'PENDING'
                                : 'PROCESSING';
                            context.read<OrderBloc>().add(
                                  FilterOrdersByDisplayStatus(
                                    orderState.displayStatusFilter == target
                                        ? null
                                        : target,
                                  ),
                                );
                          },
                        ),
                        DashboardMetric(
                          label: 'Delivered',
                          value: AppFormatters.formatNumber(
                              orderState.summaryDeliveredCount),
                          detail:
                              '${AppFormatters.formatNumber(orderState.summaryShippedCount)} shipped in transit',
                          icon: Icons.task_alt_rounded,
                          color: const Color(0xFF10B981),
                          selected:
                              orderState.displayStatusFilter == 'DELIVERED',
                          onTap: () => context.read<OrderBloc>().add(
                                FilterOrdersByDisplayStatus(
                                  orderState.displayStatusFilter == 'DELIVERED'
                                      ? null
                                      : 'DELIVERED',
                                ),
                              ),
                        ),
                      ];

                      if (w >= 980) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < cards.length; i++) ...[
                                if (i > 0) const SizedBox(width: gap),
                                Expanded(child: cards[i]),
                              ],
                            ],
                          ),
                        );
                      }

                      final cols = w >= 560 ? 2 : 1;
                      final cardWidth = (w - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: cards
                            .map((c) => SizedBox(width: cardWidth, child: c))
                            .toList(),
                      );
                    },
                  ),

                  const SizedBox(height: 14),

                  // ── Search, Dropdown Filters & Dashboard Date Filter ──────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF141A17) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF222C27)
                            : const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 900;
                            final searchField = SizedBox(
                              height: 38,
                              width: isWide ? null : double.infinity,
                              child: TextField(
                                controller: _searchController,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFFF1F5F9)
                                      : const Color(0xFF0F172A),
                                ),
                                onChanged: (val) {
                                  setState(() {});
                                  _searchDebounce?.cancel();
                                  _searchDebounce = Timer(
                                      const Duration(milliseconds: 300), () {
                                    context
                                        .read<OrderBloc>()
                                        .add(SearchOrders(val));
                                  });
                                },
                                decoration: InputDecoration(
                                  hintText:
                                      'Search order number, customer, phone, or email...',
                                  hintStyle: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : const Color(0xFF64748B),
                                  ),
                                  isDense: true,
                                  filled: true,
                                  fillColor: isDark
                                      ? const Color(0xFF0B0F0D)
                                      : const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: isDark
                                          ? const Color(0xFF222C27)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: isDark
                                          ? const Color(0xFF222C27)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  prefixIcon: const Icon(Icons.search_rounded,
                                      size: 18),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear_rounded,
                                              size: 16),
                                          onPressed: () {
                                            _searchDebounce?.cancel();
                                            _searchController.clear();
                                            context
                                                .read<OrderBloc>()
                                                .add(const SearchOrders(''));
                                          },
                                        )
                                      : null,
                                ),
                              ),
                            );

                            final hasActiveFilters =
                                orderState.displayStatusFilter != null ||
                                    orderState.filters.isNotEmpty ||
                                    _searchController.text.trim().isNotEmpty;

                            final dropdowns = Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _buildFilterDropdown(
                                  value: orderState.displayStatusFilter ?? '',
                                  isDark: isDark,
                                  options: [
                                    (value: '', label: 'All Statuses'),
                                    ...OrderStatusX.adminFilters.map((s) => (
                                          value: s.monitoringApiValue,
                                          label: switch (s.monitoringApiValue) {
                                            'PENDING' => 'Pending',
                                            'PROCESSING' => 'Processing',
                                            'SHIPPED' => 'Shipped',
                                            'OUT_FOR_DELIVERY' =>
                                              'Out for Delivery',
                                            'DELIVERED' => 'Delivered',
                                            'CANCELLED' => 'Cancelled',
                                            'RTO' => 'RTO',
                                            _ => s.label,
                                          },
                                        )),
                                  ],
                                  onChanged: (val) => context
                                      .read<OrderBloc>()
                                      .add(FilterOrdersByDisplayStatus(
                                          val == null || val.isEmpty
                                              ? null
                                              : val)),
                                ),
                                _buildFilterDropdown(
                                  value: orderState
                                          .filters['paymentDisplayStatus'] ??
                                      '',
                                  isDark: isDark,
                                  options: const [
                                    (value: '', label: 'All Payments'),
                                    (value: 'PENDING', label: 'Pending'),
                                    (value: 'PREPAID', label: 'Prepaid'),
                                    (
                                      value: 'PARTIALLY_PAID',
                                      label: 'Partially Paid'
                                    ),
                                    (value: 'FAILED', label: 'Failed'),
                                  ],
                                  onChanged: (val) => _updateFilter(
                                      orderState, 'paymentDisplayStatus', val),
                                ),
                                _buildFilterDropdown(
                                  value:
                                      orderState.filters['paymentMethod'] ?? '',
                                  isDark: isDark,
                                  options: const [
                                    (value: '', label: 'All Methods'),
                                    (value: 'PREPAID', label: 'Online'),
                                    (value: 'PARTIAL', label: 'Partial paid'),
                                    (value: 'COD', label: 'COD'),
                                  ],
                                  onChanged: (val) => _updateFilter(
                                      orderState, 'paymentMethod', val),
                                ),
                                if (hasActiveFilters)
                                  TextButton.icon(
                                    onPressed: _clearAllFilters,
                                    icon: const Icon(Icons.close_rounded,
                                        size: 15),
                                    label: const Text('Clear',
                                        style: TextStyle(fontSize: 12)),
                                  ),
                              ],
                            );

                            if (isWide) {
                              return Row(
                                children: [
                                  Expanded(child: searchField),
                                  const SizedBox(width: 10),
                                  dropdowns,
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                searchField,
                                const SizedBox(height: 10),
                                dropdowns,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Builder(
                          builder: (context) {
                            final activePreset = _activeDatePreset(orderState);
                            final activeMonth = _activeMonth(orderState);
                            final isCustomNonMonth =
                                activePreset == 'custom' && activeMonth == null;
                            final customLabel = isCustomNonMonth
                                ? '${orderState.filters['from']} – ${orderState.filters['to']}'
                                : 'Custom dates';

                            return Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _buildDatePill(
                                  label: 'All Time',
                                  selected: activePreset == 'all',
                                  primaryColor: primaryColor,
                                  isDark: isDark,
                                  onTap: () =>
                                      _applyDatePreset(orderState, 'all'),
                                ),
                                _buildDatePill(
                                  label: 'Weekly (7d)',
                                  selected: activePreset == '7d',
                                  primaryColor: primaryColor,
                                  isDark: isDark,
                                  onTap: () =>
                                      _applyDatePreset(orderState, '7d'),
                                ),
                                _buildDatePill(
                                  label: 'Last 30d',
                                  selected: activePreset == '30d',
                                  primaryColor: primaryColor,
                                  isDark: isDark,
                                  onTap: () =>
                                      _applyDatePreset(orderState, '30d'),
                                ),
                                _buildDatePill(
                                  label: customLabel,
                                  icon: Icons.date_range_outlined,
                                  selected: isCustomNonMonth,
                                  primaryColor: primaryColor,
                                  isDark: isDark,
                                  onTap: () => _pickCustomDateRange(orderState),
                                ),
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  child: Text(
                                    '·',
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFF64748B)
                                          : const Color(0xFF94A3B8),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                for (var i = 0; i < _months.length; i++)
                                  _buildDatePill(
                                    label: _months[i],
                                    selected: activeMonth == i + 1,
                                    primaryColor: primaryColor,
                                    isDark: isDark,
                                    onTap: () =>
                                        _applyMonthFilter(orderState, i + 1),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // ── Orders Data Table ─────────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF141A17) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF222C27)
                            : const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Orders List ($totalItems matching)',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: isDark
                                ? const Color(0xFFF8FAFC)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 10),

                        if (orderState.errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(orderState.errorMessage!,
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error)),
                          ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth < 760) {
                              return _buildCompactOrders(
                                  context, pagedOrders, orderState);
                            }
                            return CustomTable(
                              minWidth: 950,
                              isLoading: orderState.isLoading,
                              isRefreshing: orderState.isRefreshing,
                              loadingRowCount: 8,
                              emptyMessage:
                                  'No orders found matching your criteria',
                              columns: const [
                                TableColumnDef(label: 'Order #', flex: 2),
                                TableColumnDef(label: 'Customer', flex: 3),
                                TableColumnDef(label: 'Items & SKU', flex: 3),
                                TableColumnDef(label: 'Payment', flex: 2),
                                TableColumnDef(label: 'Date & Time', flex: 2),
                                TableColumnDef(label: 'Status', flex: 2),
                                TableColumnDef(
                                    label: 'Actions',
                                    width: 90,
                                    alignment: Alignment.centerRight),
                              ],
                              rows: pagedOrders.map((order) {
                                return [
                                  // Order #
                                  InkWell(
                                    onTap: () =>
                                        _navigateToOrderDetails(context, order),
                                    borderRadius: BorderRadius.circular(4),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          order.orderNumber,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                            color: primaryColor,
                                          ),
                                        ),
                                        Text(
                                          'ID: ${order.id.length > 8 ? order.id.substring(order.id.length - 8) : order.id}',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            color: isDark
                                                ? const Color(0xFF94A3B8)
                                                : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Customer
                                  InkWell(
                                    onTap: () =>
                                        _navigateToOrderDetails(context, order),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          order.customerName,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            color: isDark
                                                ? const Color(0xFFF8FAFC)
                                                : const Color(0xFF0F172A),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          order.customerPhone,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: isDark
                                                ? const Color(0xFFCBD5E1)
                                                : const Color(0xFF475569),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Items & Amount
                                  InkWell(
                                    onTap: () =>
                                        _navigateToOrderDetails(context, order),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (order.items.isNotEmpty)
                                          ImagePreview(
                                            url: order.items.first.image,
                                            width: 32,
                                            height: 32,
                                            borderRadius: 5,
                                            enableEnlarge: true,
                                            title: order.items.first.title,
                                            subtitle: order.items.first.sku !=
                                                    null
                                                ? 'SKU: ${order.items.first.sku}'
                                                : null,
                                          ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                _orderAmountLabel(order),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: isDark
                                                      ? const Color(0xFF34D399)
                                                      : const Color(0xFF059669),
                                                ),
                                              ),
                                              Text(
                                                order.items.isNotEmpty &&
                                                        order.items.first.sku !=
                                                            null &&
                                                        order.items.first.sku!
                                                            .isNotEmpty
                                                    ? 'SKU: ${order.items.first.sku}'
                                                    : '${order.items.length} item(s)',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: isDark
                                                      ? const Color(0xFF94A3B8)
                                                      : const Color(0xFF64748B),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Payment
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        order.paymentMethodLabel,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? const Color(0xFFE2E8F0)
                                              : const Color(0xFF334155),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        order.paymentStatusLabel,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: switch (order.paymentStatus
                                              .trim()
                                              .toLowerCase()) {
                                            'prepaid' ||
                                            'partially_paid' =>
                                              const Color(0xFF10B981),
                                            'failed' => const Color(0xFFEF4444),
                                            _ => const Color(0xFFF59E0B),
                                          },
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Date & Time
                                  Text(
                                    AppFormatters.formatOrderTimestamp(
                                        order.createdAt),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: isDark
                                          ? const Color(0xFFCBD5E1)
                                          : const Color(0xFF475569),
                                    ),
                                  ),

                                  // Status
                                  _buildOrderStatus(order),

                                  // Actions
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TableActionButton.view(
                                        tooltip: 'View Order Details',
                                        onTap: () => _navigateToOrderDetails(
                                            context, order),
                                      ),
                                    ],
                                  ),
                                ];
                              }).toList(),
                            );
                          },
                        ),

                        const SizedBox(height: 10),

                        // ── Pagination Footer ─────────────────────────────────
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF0B0F0D).withValues(alpha: 0.4)
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF222C27)
                                  : const Color(0xFFE2E8F0),
                              width: 0.8,
                            ),
                          ),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              // Left: Count & Page size selector
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    orderState.status ==
                                            OrderStateStatus.loading
                                        ? 'Loading orders…'
                                        : totalItems == 0
                                            ? 'No orders'
                                            : 'Showing ${startIndex + 1}–$endIndex of $totalItems orders',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? const Color(0xFFF1F5F9)
                                          : const Color(0xFF334155),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Text(
                                    'Rows per page:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? const Color(0xFFF1F5F9)
                                          : const Color(0xFF334155),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      value: orderState.limit,
                                      dropdownColor: isDark
                                          ? const Color(0xFF141A17)
                                          : Colors.white,
                                      items: const [
                                        DropdownMenuItem(
                                            value: 10,
                                            child: Text('10',
                                                style:
                                                    TextStyle(fontSize: 12))),
                                        DropdownMenuItem(
                                            value: 20,
                                            child: Text('20',
                                                style:
                                                    TextStyle(fontSize: 12))),
                                        DropdownMenuItem(
                                            value: 50,
                                            child: Text('50',
                                                style:
                                                    TextStyle(fontSize: 12))),
                                        DropdownMenuItem(
                                            value: 100,
                                            child: Text('100',
                                                style:
                                                    TextStyle(fontSize: 12))),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) {
                                          context.read<OrderBloc>().add(
                                              LoadOrders(page: 1, limit: val));
                                        }
                                      },
                                    ),
                                  ),
                                ],
                              ),

                              // Right: Page navigation buttons
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.first_page_rounded,
                                        size: 18),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                        width: 26, height: 26),
                                    tooltip: 'First Page',
                                    onPressed: safeCurrentPage > 1
                                        ? () => context
                                            .read<OrderBloc>()
                                            .add(LoadOrders(page: 1))
                                        : null,
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.chevron_left_rounded,
                                        size: 18),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                        width: 26, height: 26),
                                    tooltip: 'Previous Page',
                                    onPressed: safeCurrentPage > 1
                                        ? () => context.read<OrderBloc>().add(
                                            LoadOrders(
                                                page: safeCurrentPage - 1))
                                        : null,
                                  ),
                                  const SizedBox(width: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color:
                                          primaryColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'Page $safeCurrentPage of $totalPages',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                        width: 26, height: 26),
                                    tooltip: 'Next Page',
                                    onPressed: safeCurrentPage < totalPages
                                        ? () => context.read<OrderBloc>().add(
                                            LoadOrders(
                                                page: safeCurrentPage + 1))
                                        : null,
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.last_page_rounded,
                                        size: 18),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                        width: 26, height: 26),
                                    tooltip: 'Last Page',
                                    onPressed: safeCurrentPage < totalPages
                                        ? () => context
                                            .read<OrderBloc>()
                                            .add(LoadOrders(page: totalPages))
                                        : null,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
