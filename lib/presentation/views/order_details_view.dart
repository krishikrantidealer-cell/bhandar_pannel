import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/routing/route_paths.dart';
import '../../core/utils/formatters.dart';
import '../../logic/orders/order_bloc.dart';
import '../../logic/orders/order_detail_cubit.dart';
import '../../logic/orders/order_event.dart';
import '../../logic/orders/order_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/order_model.dart';
import '../widgets/image_preview.dart';

class OrderDetailsView extends StatelessWidget {
  final String orderId;
  final OrderModel? initialOrder;

  const OrderDetailsView({super.key, required this.orderId, this.initialOrder});

  @override
  Widget build(BuildContext context) => BlocProvider(
        key: ValueKey(orderId),
        create: (context) => OrderDetailCubit(
            context.read<OrderBloc>().repository, orderId, initialOrder)
          ..load(),
        child: _OrderDetailsScreen(orderId: orderId),
      );
}

class _OrderDetailsScreen extends StatefulWidget {
  const _OrderDetailsScreen({required this.orderId});
  final String orderId;

  @override
  State<_OrderDetailsScreen> createState() => _OrderDetailsViewState();
}

class _OrderDetailsViewState extends State<_OrderDetailsScreen> {
  OrderDetailCubit get _orderDetail => context.read<OrderDetailCubit>();
  OrderModel? get _detail => _orderDetail.state.order.data;
  bool get _loadingDetail => _orderDetail.state.order.loading;
  bool get _verifiedDetail => _orderDetail.state.verified;
  bool _saving = false;
  String? _actionError;
  String? get _detailError => _actionError ?? _orderDetail.state.order.error;
  bool get _loadingCases => _orderDetail.state.cases.loading;
  bool get _loadingShipments => _orderDetail.state.shipments.loading;
  Map<String, dynamic> get _shipmentsData => _orderDetail.state.shipments.data;
  List<Map<String, dynamic>> get _cases => _caseRows('cases');
  List<Map<String, dynamic>> get _manualRefunds => _caseRows('manualRefunds');
  List<Map<String, dynamic>> _caseRows(String key) =>
      ((_orderDetail.state.cases.data[key] as List?) ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
  Map<String, dynamic> get _caseOrderSummary {
    final order = _orderDetail.state.cases.data['order'];
    return order is Map ? Map<String, dynamic>.from(order) : const {};
  }

  Future<void> _loadDetail() {
    setState(() => _actionError = null);
    return _orderDetail.load();
  }

  Future<void> _submitOrderAction(
    OrderModel order,
    String operation,
    Map<String, dynamic> body,
  ) async {
    if (_saving) return;
    final bloc = context.read<OrderBloc>();
    setState(() {
      _saving = true;
      _actionError = null;
    });
    try {
      final updated =
          await bloc.repository.performOrderAction(order.id, operation, body);
      if (!bloc.isClosed) bloc.add(const LoadOrders(refresh: true));
      if (mounted) {
        await _orderDetail.applyOrder(updated);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order updated successfully.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied to clipboard'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildStatusBadge(OrderStatus status, {String? label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: status.badgeBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: status.badgeFg.withValues(alpha: 0.25),
          width: 0.8,
        ),
      ),
      child: Text(
        label ?? status.label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: status.badgeFg,
        ),
      ),
    );
  }

  Color _paymentStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'captured':
        return const Color(0xFF10B981);
      case 'authorized':
        return const Color(0xFF3B82F6);
      case 'refunded':
        return const Color(0xFF8B5CF6);
      case 'failed':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFFF59E0B);
    }
  }

  Color _itemStatusColor(String status) {
    switch (status.toUpperCase()) {
      case 'CONFIRMED':
        return const Color(0xFF3B82F6);
      case 'DISPATCHED':
        return const Color(0xFF8B5CF6);
      case 'DELIVERED':
        return const Color(0xFF10B981);
      case 'CANCELLED':
      case 'FAILED':
        return const Color(0xFFEF4444);
      case 'RETURN_REQUESTED':
      case 'RETURNED':
      case 'REFUNDED':
        return const Color(0xFFF59E0B);
      default:
        return const Color(0xFF94A3B8);
    }
  }

  Widget _buildPill(String text, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Flexible(
              child: Text(
            text,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<OrderDetailCubit>();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        final primaryColor = themeState.currentPalette.primary;

        return BlocBuilder<OrderBloc, OrderState>(
          builder: (context, orderState) {
            final order = _detail;

            if (order == null) {
              if (_loadingDetail) {
                return Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                  ),
                );
              }
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 54,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Order Not Found',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFFF1F5F9)
                            : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'The order with ID "${widget.orderId}" could not be located.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => context.go(RoutePaths.orders),
                      icon: const Icon(Icons.arrow_back_rounded, size: 16),
                      label: const Text('Return to Orders List'),
                    ),
                  ],
                ),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final maxW = constraints.maxWidth;
                final isCompact = maxW < 760;
                final stackTwoCol = maxW < 960;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(
                        context,
                        order,
                        isDark,
                        primaryColor,
                        isCompact,
                      ),
                      const SizedBox(height: 14),
                      _buildHeroBanner(
                        context,
                        order,
                        isDark,
                        themeState,
                        isCompact,
                      ),
                      if (_detailError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFEF4444).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFEF4444)
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: Color(0xFFEF4444),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _detailError!,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFFEF4444),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_saving) ...[
                        const SizedBox(height: 8),
                        const LinearProgressIndicator(),
                      ],
                      const SizedBox(height: 16),

                      // Customer & Shipping Row
                      if (stackTwoCol)
                        Column(
                          children: [
                            _buildCustomerAndNotesCard(
                              context,
                              order,
                              isDark,
                              themeState,
                            ),
                            const SizedBox(height: 16),
                            _buildShippingAndLogisticsCard(
                              context,
                              order,
                              isDark,
                              themeState,
                            ),
                          ],
                        )
                      else
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _buildCustomerAndNotesCard(
                                  context,
                                  order,
                                  isDark,
                                  themeState,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildShippingAndLogisticsCard(
                                  context,
                                  order,
                                  isDark,
                                  themeState,
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 16),

                      // Full-width Items Summary & Actions Table
                      _buildItemsCard(
                        context,
                        order,
                        isDark,
                        themeState,
                        primaryColor,
                      ),

                      const SizedBox(height: 16),

                      // Financial Summary & Status Timeline Row
                      if (stackTwoCol)
                        Column(
                          children: [
                            _buildFinancialSummaryCard(
                              context,
                              order,
                              isDark,
                              themeState,
                            ),
                            const SizedBox(height: 16),
                            _buildTimelineCard(
                              context,
                              order,
                              isDark,
                              themeState,
                            ),
                          ],
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _buildFinancialSummaryCard(
                                context,
                                order,
                                isDark,
                                themeState,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              flex: 4,
                              child: _buildTimelineCard(
                                context,
                                order,
                                isDark,
                                themeState,
                              ),
                            ),
                          ],
                        ),

                      const SizedBox(height: 16),

                      // Admin Shipment Operations & Customer Tracking
                      _buildShipmentOperationsCard(
                        context,
                        order,
                        isDark,
                        primaryColor,
                      ),

                      const SizedBox(height: 16),

                      // Offline Cases, Collections & Manual Refund Ledger
                      _buildOfflineCasesAndLedgerCard(
                        context,
                        order,
                        isDark,
                        themeState,
                        primaryColor,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    OrderModel order,
    bool isDark,
    Color primaryColor,
    bool isCompact,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final breadcrumb = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        InkWell(
          onTap: () => context.go(RoutePaths.orders),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF141A17) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back_rounded, size: 15, color: primaryColor),
                const SizedBox(width: 6),
                Text(
                  'Orders',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        Icon(
          Icons.chevron_right_rounded,
          size: 16,
          color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8),
        ),
        Text(
          order.orderNumber,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
          ),
        ),
      ],
    );

    final cancellable = _verifiedDetail &&
        !_loadingCases &&
        !_loadingShipments &&
        _orderDetail.state.cases.error == null &&
        _orderDetail.state.shipments.error == null &&
        const {OrderStatus.notConfirmed, OrderStatus.confirmed}.contains(order.status) &&
        order.items.isNotEmpty &&
        order.items.every((item) => const {'PENDING', 'CONFIRMED'}
            .contains(item.itemStatus.toUpperCase())) &&
        _shipmentsData['operations'] is List &&
        (_shipmentsData['operations'] as List).every((operation) =>
            operation is Map && operation['bookingState'] == 'CANCELLED') &&
        order.fulfillments.every((entry) {
          final shipments = entry['shipments'];
          return shipments == null ||
              (shipments is List &&
                  shipments.every((shipment) =>
                      shipment is Map && shipment['status'] == 'CANCELLED'));
        });
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (cancellable)
          OutlinedButton.icon(
            onPressed: _saving ? null : () => _cancelOrderWithoutActiveShipment(order),
            icon: const Icon(Icons.cancel_outlined, size: 16),
            label: const Text('Cancel Order'),
          ),
        OutlinedButton.icon(
          onPressed: () => _copyToClipboard(order.orderNumber, 'Order Number'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            side: BorderSide(color: borderColor),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.copy_rounded, size: 14),
          label: const Text('Copy ID', style: TextStyle(fontSize: 12)),
        ),
        ElevatedButton.icon(
          onPressed: _loadingDetail || _saving ? null : _loadDetail,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          icon: const Icon(Icons.refresh_rounded, size: 15),
          label: const Text(
            'Refresh',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          breadcrumb,
          const SizedBox(height: 10),
          actions,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(child: breadcrumb),
        const SizedBox(width: 12),
        actions,
      ],
    );
  }

  Widget _buildHeroBanner(
    BuildContext context,
    OrderModel order,
    bool isDark,
    ThemeState themeState,
    bool isCompact,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final totalUnits = order.items.fold<int>(0, (sum, i) => sum + i.quantity);
    final payStatusColor = _paymentStatusColor(order.paymentStatus);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF0E291F), Color(0xFF141A17)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFECFDF5), Color(0xFFFFFFFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(themeState.borderRadius),
        border: Border.all(
          color: isDark
              ? const Color(0xFF10B981).withValues(alpha: 0.35)
              : const Color(0xFF10B981).withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.status == OrderStatus.cancelled
                          ? 'ORIGINAL ORDER TOTAL'
                          : 'ORDER VALUE',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: isDark
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF047857),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          AppFormatters.formatCurrency(
                            order.status == OrderStatus.cancelled
                                ? order.originalOrderTotal
                                : order.totalAmount,
                          ),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                            color: isDark
                                ? const Color(0xFFF8FAFC)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                        _buildStatusBadge(
                          order.status,
                          label: 'Order: ${order.status.label}',
                        ),
                        if (order.courierStatus == 'CANCELLED')
                          _buildStatusBadge(
                            OrderStatus.cancelled,
                            label: 'Shipment cancelled',
                          ),
                        _buildPill(
                          order.paymentStatus.isNotEmpty
                              ? 'Payment: ${order.paymentStatus.toUpperCase()}'
                              : 'Payment: CREATED',
                          payStatusColor,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Placed on ${AppFormatters.formatOrderTimestamp(order.createdAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isCompact)
                _buildPill(
                  '$totalUnits ${totalUnits == 1 ? 'Unit' : 'Units'} · ${order.items.length} ${order.items.length == 1 ? 'Item' : 'Items'}',
                  const Color(0xFF10B981),
                  icon: Icons.shopping_bag_outlined,
                ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _buildHeroMetaItem(
                icon: Icons.payments_outlined,
                label: 'PAYMENT METHOD',
                value: order.paymentMethod.isNotEmpty
                    ? order.paymentMethod.toUpperCase()
                    : '—',
                isDark: isDark,
              ),
              _buildHeroMetaItem(
                icon: Icons.account_balance_wallet_outlined,
                label: 'PROVIDER',
                value: order.paymentProvider.isNotEmpty
                    ? order.paymentProvider
                    : (order.paymentMethod == 'COD' ? 'COD' : 'RAZORPAY'),
                isDark: isDark,
              ),
              if (order.providerOrderId.isNotEmpty)
                InkWell(
                  onTap: () => _copyToClipboard(
                    order.providerOrderId,
                    'Provider Order ID',
                  ),
                  child: _buildHeroMetaItem(
                    icon: Icons.tag_rounded,
                    label: 'PROVIDER ORDER ID',
                    value: order.providerOrderId,
                    isDark: isDark,
                  ),
                ),
              if (order.inventoryReservationStatus.isNotEmpty)
                _buildHeroMetaItem(
                  icon: Icons.inventory_2_outlined,
                  label: 'INVENTORY',
                  value: order.inventoryReservationStatus.toUpperCase(),
                  isDark: isDark,
                ),
              if (order.couponCode.isNotEmpty)
                _buildHeroMetaItem(
                  icon: Icons.local_offer_outlined,
                  label: 'COUPON',
                  value: order.couponCode,
                  isDark: isDark,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroMetaItem({
    required IconData icon,
    required String label,
    required String value,
    required bool isDark,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: const Color(0xFF10B981),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color:
                    isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color:
                    isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Color iconColor,
    required bool isDark,
    required ThemeState themeState,
    required Widget child,
    Widget? trailing,
  }) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141A17) : Colors.white,
        borderRadius: BorderRadius.circular(themeState.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: iconColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
              if (trailing != null) Flexible(child: trailing),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildCustomerAndNotesCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    ThemeState themeState,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final wellColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);
    final canOperate = _verifiedDetail && !_saving && !_loadingDetail;

    return _buildSectionCard(
      title: 'Customer & Notes',
      icon: Icons.person_outline_rounded,
      iconColor: const Color(0xFF3B82F6),
      isDark: isDark,
      themeState: themeState,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    order.customerName.isNotEmpty
                        ? order.customerName[0].toUpperCase()
                        : 'C',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF3B82F6),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.customerName.isNotEmpty
                          ? order.customerName
                          : 'Customer',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? const Color(0xFFF8FAFC)
                            : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            order.customerPhone.isNotEmpty
                                ? order.customerPhone
                                : 'No phone',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? const Color(0xFFCBD5E1)
                                  : const Color(0xFF475569),
                            ),
                          ),
                        ),
                        if (order.customerPhone.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: () => _copyToClipboard(
                              order.customerPhone,
                              'Phone number',
                            ),
                            child: const Icon(
                              Icons.copy_rounded,
                              size: 13,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (order.customerEmail != null &&
              order.customerEmail!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.email_outlined,
                  size: 14,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.customerEmail!,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF475569),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (order.checkoutNote.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: wellColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CUSTOMER CHECKOUT NOTE',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    order.checkoutNote,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark
                          ? const Color(0xFFE2E8F0)
                          : const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, color: borderColor),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'INTERNAL ADMIN NOTES',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
              TextButton.icon(
                onPressed: canOperate ? () => _editNotes(order) : null,
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.edit_outlined, size: 13),
                label: const Text('Edit', style: TextStyle(fontSize: 11.5)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: wellColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              order.notes.isNotEmpty
                  ? order.notes
                  : 'No internal notes added yet.',
              style: TextStyle(
                fontSize: 12,
                color: order.notes.isNotEmpty
                    ? (isDark
                        ? const Color(0xFFE2E8F0)
                        : const Color(0xFF334155))
                    : (isDark
                        ? const Color(0xFF64748B)
                        : const Color(0xFF94A3B8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShippingAndLogisticsCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    ThemeState themeState,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final wellColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);

    final shipments = <Map<String, dynamic>>[];
    for (final f in order.fulfillments) {
      for (final s in (f['shipments'] as List? ?? const []).whereType<Map>()) {
        shipments.add(Map<String, dynamic>.from(s));
      }
    }

    final showBilling = order.billingAddress.isNotEmpty &&
        order.billingAddress != order.shippingAddress;

    return _buildSectionCard(
      title: 'Shipping & Logistics',
      icon: Icons.local_shipping_outlined,
      iconColor: const Color(0xFF10B981),
      isDark: isDark,
      themeState: themeState,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SHIPPING ADDRESS',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            order.shippingAddress.isNotEmpty
                ? order.shippingAddress
                : 'No physical shipping address provided',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155),
            ),
          ),
          if (order.shippingPincode.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'PIN Code: ${order.shippingPincode}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color:
                    isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
          ],
          if (showBilling) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: borderColor),
            const SizedBox(height: 10),
            Text(
              'BILLING ADDRESS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color:
                    isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              order.billingAddress,
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color:
                    isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: wellColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: borderColor),
            ),
            child: shipments.isEmpty
                ? Row(
                    children: [
                      Icon(
                        Icons.inventory_outlined,
                        size: 15,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Logistics partner & AWB number pending assignment.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int i = 0; i < shipments.length; i++) ...[
                        if (i > 0) ...[
                          const SizedBox(height: 8),
                          Divider(height: 1, color: borderColor),
                          const SizedBox(height: 8),
                        ],
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _buildPill(
                              (shipments[i]['status'] ?? 'PENDING').toString(),
                              _itemStatusColor(
                                (shipments[i]['status'] ?? '').toString(),
                              ),
                            ),
                            if ((shipments[i]['carrier'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Text(
                                shipments[i]['carrier'].toString(),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? const Color(0xFFF8FAFC)
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            if ((shipments[i]['trackingNumber'] ?? '')
                                .toString()
                                .isNotEmpty)
                              InkWell(
                                onTap: () => _copyToClipboard(
                                  shipments[i]['trackingNumber'].toString(),
                                  'Tracking / AWB',
                                ),
                                child: Text(
                                  'AWB: ${shipments[i]['trackingNumber']}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF10B981),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if ((shipments[i]['lastTrackingDescription'] ?? '')
                            .toString()
                            .isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            shipments[i]['lastTrackingDescription'].toString(),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    ThemeState themeState,
    Color primaryColor,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final canOperate = _verifiedDetail && !_saving && !_loadingDetail;
    final pendingItems =
        order.items.where((i) => i.itemStatus == 'PENDING').toList();
    final dispatchedItems =
        order.items.where((i) => i.itemStatus == 'DISPATCHED').toList();
    final canConfirmAll = canOperate &&
        pendingItems.isNotEmpty &&
        order.inventoryReservationStatus != 'reserved';
    final canDeliverAll = canOperate && dispatchedItems.isNotEmpty;

    return _buildSectionCard(
      title: 'Items Summary (${order.items.length})',
      icon: Icons.inventory_2_outlined,
      iconColor: const Color(0xFF3B82F6),
      isDark: isDark,
      themeState: themeState,
      trailing: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (canConfirmAll)
            ElevatedButton.icon(
              onPressed: () => _confirmBulkOperation(
                order,
                'CONFIRM',
                pendingItems,
                title: 'Confirm Pending Items',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3B82F6),
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 14),
              label:
                  const Text('Confirm All', style: TextStyle(fontSize: 11.5)),
            ),
          if (canDeliverAll)
            ElevatedButton.icon(
              onPressed: () => _confirmBulkOperation(
                order,
                'DELIVER',
                dispatchedItems,
                title: 'Mark Items Delivered',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              icon: const Icon(Icons.done_all_rounded, size: 14),
              label: const Text('Mark Delivered',
                  style: TextStyle(fontSize: 11.5)),
            ),
          _buildPill(
            '${order.items.fold<int>(0, (sum, i) => sum + i.quantity)} Total Units',
            const Color(0xFF10B981),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, tableConstraints) {
          final tableWidth = tableConstraints.maxWidth < 780
              ? 780.0
              : tableConstraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: borderColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        color: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        child: const Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                'PRODUCT & VARIANT',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'UNIT PRICE',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 1,
                              child: Text(
                                'QUANTITY',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'TAX',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'LINE TOTAL',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'STATUS',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                '',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...order.items.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final statusColor = _itemStatusColor(item.itemStatus);
                        final actions = _availableActions(order, item);

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: idx.isEven
                                ? Colors.transparent
                                : (isDark
                                    ? const Color(0xFF0B0F0D)
                                        .withValues(alpha: 0.3)
                                    : const Color(0xFFF8FAFC)),
                            border: Border(
                              top: BorderSide(
                                color: borderColor.withValues(alpha: 0.7),
                                width: 0.8,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                flex: 5,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ImagePreview(
                                      url: item.image,
                                      width: 44,
                                      height: 44,
                                      borderRadius: 8,
                                      enableEnlarge: true,
                                      title: item.title,
                                      subtitle: item.sku != null
                                          ? 'SKU: ${item.sku}'
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: isDark
                                                  ? const Color(0xFFF8FAFC)
                                                  : const Color(0xFF0F172A),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              if (item.sku != null &&
                                                  item.sku!.isNotEmpty)
                                                _buildSmallChip(
                                                  'SKU: ${item.sku}',
                                                  primaryColor,
                                                  isDark,
                                                  mono: true,
                                                ),
                                              if (item.variantTitle != null &&
                                                  item.variantTitle != item.sku)
                                                _buildSmallChip(
                                                  'Option: ${item.variantTitle}',
                                                  isDark
                                                      ? const Color(0xFFCBD5E1)
                                                      : const Color(0xFF475569),
                                                  isDark,
                                                ),
                                              if (item.packSummary.isNotEmpty)
                                                _buildSmallChip(
                                                  item.packSummary,
                                                  const Color(0xFF3B82F6),
                                                  isDark,
                                                ),
                                              if (item.categoryName.isNotEmpty)
                                                _buildSmallChip(
                                                  item.categoryName,
                                                  const Color(0xFF10B981),
                                                  isDark,
                                                ),
                                              if (item.hsnCode.isNotEmpty)
                                                _buildSmallChip(
                                                  'HSN: ${item.hsnCode}',
                                                  const Color(0xFF94A3B8),
                                                  isDark,
                                                ),
                                            ],
                                          ),
                                          if (item.cancellationReason
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              'Cancelled: ${item.cancellationReason}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFFEF4444),
                                              ),
                                            ),
                                          ],
                                          if (item.returnReason.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              'Return: ${item.returnReason}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: Color(0xFFF59E0B),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      AppFormatters.formatCurrency(
                                          item.unitPrice),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? const Color(0xFFF8FAFC)
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    if (item.listPrice > item.unitPrice)
                                      Text(
                                        AppFormatters.formatCurrency(
                                            item.listPrice),
                                        style: const TextStyle(
                                          fontSize: 10.5,
                                          decoration:
                                              TextDecoration.lineThrough,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  '${item.quantity}',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? const Color(0xFFF8FAFC)
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  AppFormatters.formatCurrency(item.taxAmount),
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  AppFormatters.formatCurrency(
                                      item.totalAmount),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF10B981),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Center(
                                  child: _buildPill(
                                    item.itemStatus.isNotEmpty
                                        ? item.itemStatus.replaceAll('_', ' ')
                                        : 'PENDING',
                                    statusColor,
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 44,
                                child: item.itemOrderId.isEmpty
                                    ? const SizedBox.shrink()
                                    : PopupMenuButton<String>(
                                        enabled:
                                            canOperate && actions.isNotEmpty,
                                        tooltip: 'Actions for ${item.title}',
                                        onSelected: (action) =>
                                            _confirmItemOperation(
                                          order,
                                          item,
                                          action,
                                        ),
                                        itemBuilder: (_) => actions.entries
                                            .map(
                                              (choice) => PopupMenuItem(
                                                value: choice.key,
                                                child: Text(choice.value),
                                              ),
                                            )
                                            .toList(),
                                      ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSmallChip(
    String label,
    Color color,
    bool isDark, {
    bool mono = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 0.7),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          fontFamily: mono ? 'monospace' : null,
          color: color,
        ),
      ),
    );
  }

  Widget _buildFinancialSummaryCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    ThemeState themeState,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final wellColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);

    final onlinePaid = order.onlineAmountCaptured > 0
        ? order.onlineAmountCaptured
        : order.advanceAmountPaid;
    final dueBalance = order.codDue > 0 ? order.codDue : order.remainingAmount;
    final paidRatio = order.totalAmount > 0
        ? (onlinePaid / order.totalAmount).clamp(0.0, 1.0)
        : 0.0;

    return _buildSectionCard(
      title: 'Financial & Payment Summary',
      icon: Icons.payments_outlined,
      iconColor: const Color(0xFF10B981),
      isDark: isDark,
      themeState: themeState,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSummaryRow(
            'Gross Merchandise Value',
            AppFormatters.formatCurrency(
                order.subtotal > 0 ? order.subtotal : order.totalAmount),
            isDark,
          ),
          if (order.productSavingsTotal > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Product Savings (MRP - Sale)',
              '-${AppFormatters.formatCurrency(order.productSavingsTotal)}',
              isDark,
              color: const Color(0xFF10B981),
            ),
          ],
          if (order.couponDiscountTotal > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              order.couponCode.isNotEmpty
                  ? 'Coupon Discount (${order.couponCode})'
                  : 'Coupon Discount',
              '-${AppFormatters.formatCurrency(order.couponDiscountTotal)}',
              isDark,
              color: const Color(0xFF10B981),
            ),
          ] else if (order.discount > 0 && order.productSavingsTotal == 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              order.couponCode.isNotEmpty
                  ? 'Discount (${order.couponCode})'
                  : 'Discount Applied',
              '-${AppFormatters.formatCurrency(order.discount)}',
              isDark,
              color: const Color(0xFF10B981),
            ),
          ],
          if (order.taxTotal > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Included Tax / GST',
              AppFormatters.formatCurrency(order.taxTotal),
              isDark,
            ),
          ],
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Delivery / Shipping Fee',
            order.deliveryCharge > 0
                ? AppFormatters.formatCurrency(order.deliveryCharge)
                : 'FREE',
            isDark,
            color: order.deliveryCharge > 0 ? null : const Color(0xFF10B981),
          ),
          if (order.providerDeliveryCost > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Estimated Courier Shipping Cost',
              AppFormatters.formatCurrency(order.providerDeliveryCost),
              isDark,
              color: const Color(0xFF64748B),
            ),
          ],
          if (order.codCharges > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'COD Handling Charges',
              AppFormatters.formatCurrency(order.codCharges),
              isDark,
            ),
          ],
          if (order.providerCodCost > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Estimated Courier COD Cost',
              AppFormatters.formatCurrency(order.providerCodCost),
              isDark,
              color: const Color(0xFF64748B),
            ),
          ],
          if (order.manualRefundTotal > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Manual Bank Refund Total',
              '-${AppFormatters.formatCurrency(order.manualRefundTotal)}',
              isDark,
              color: const Color(0xFF8B5CF6),
            ),
          ],
          if (order.cancelledAmount > 0) ...[
            _buildSummaryRow(
              'Original order total',
              AppFormatters.formatCurrency(order.originalOrderTotal),
              isDark,
            ),
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Cancelled Items Value',
              '-${AppFormatters.formatCurrency(order.cancelledAmount)}',
              isDark,
              color: const Color(0xFFEF4444),
            ),
          ],
          if (order.refundedTotal > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Refunded Total',
              '-${AppFormatters.formatCurrency(order.refundedTotal)}',
              isDark,
              color: const Color(0xFF8B5CF6),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.status == OrderStatus.cancelled
                          ? 'Amount due'
                          : 'Current Order Total',
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Via ${order.paymentMethod} · Status: ${order.paymentStatus}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              Text(
                AppFormatters.formatCurrency(order.totalAmount),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
          ),
          if (onlinePaid > 0 || dueBalance > 0) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: wellColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'PAYMENT SPLIT & SETTLEMENT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      Text(
                        '${(paidRatio * 100).round()}% Paid Online',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: paidRatio,
                      minHeight: 6,
                      backgroundColor: isDark
                          ? const Color(0xFF222C27)
                          : const Color(0xFFE2E8F0),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF10B981),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ONLINE CAPTURED',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          Text(
                            AppFormatters.formatCurrency(onlinePaid),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'DUE BALANCE (COD)',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          Text(
                            AppFormatters.formatCurrency(dueBalance),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: dueBalance > 0
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (order.transactions.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'PAYMENT TRANSACTIONS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 8),
            for (final tx in order.transactions)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    _buildPill(
                      (tx['status'] ?? '').toString().toUpperCase(),
                      _paymentStatusColor((tx['status'] ?? '').toString()),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        [
                          tx['type'],
                          tx['providerPaymentId'],
                        ]
                            .whereType<String>()
                            .where((s) => s.isNotEmpty)
                            .join(' · '),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      AppFormatters.formatCurrency(
                        (tx['amount'] as num?)?.toDouble() ?? 0,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (order.refunds.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'REFUNDS',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 8),
            for (final refund in order.refunds)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    _buildPill(
                      (refund['status'] ?? '').toString().toUpperCase(),
                      const Color(0xFF8B5CF6),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (refund['reason'] ?? 'Refund').toString(),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      AppFormatters.formatCurrency(
                        (refund['amount'] as num?)?.toDouble() ?? 0,
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8B5CF6),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildTimelineCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    ThemeState themeState,
  ) {
    final history = order.statusHistory.reversed.toList();
    return _buildSectionCard(
      title: 'Order Timeline',
      icon: Icons.history_rounded,
      iconColor: const Color(0xFF8B5CF6),
      isDark: isDark,
      themeState: themeState,
      child: history.isEmpty
          ? Text(
              'Placed on ${AppFormatters.formatOrderTimestamp(order.createdAt)}',
              style: TextStyle(
                fontSize: 12,
                color:
                    isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            )
          : Column(
              children: [
                for (int i = 0; i < history.length; i++)
                  _buildTimelineEntry(
                    history[i],
                    isLast: i == history.length - 1,
                    isDark: isDark,
                  ),
              ],
            ),
    );
  }

  Widget _buildTimelineEntry(
    Map<String, dynamic> entry, {
    required bool isLast,
    required bool isDark,
  }) {
    final statusStr = (entry['status'] ?? '').toString();
    final actor = (entry['actor'] ?? 'SYSTEM').toString();
    final note = (entry['note'] ?? '').toString();
    final occurredAt = entry['occurredAt'] != null
        ? DateTime.tryParse(entry['occurredAt'].toString())
        : null;
    final color = _itemStatusColor(statusStr);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            if (!isLast)
              Container(
                width: 1.5,
                height: 36,
                color:
                    isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
              ),
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      statusStr,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '· $actor',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    note,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF334155),
                    ),
                  ),
                ],
                if (occurredAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.formatDate(occurredAt),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark
                          ? const Color(0xFF64748B)
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Map<String, String> _availableActions(OrderModel order, OrderItem item) => {
        if (item.itemStatus == 'PENDING' &&
            order.inventoryReservationStatus != 'reserved')
          'CONFIRM': 'Confirm item',
        if (item.itemStatus == 'DISPATCHED')
          'DELIVER': 'Mark fulfillment delivered',
      };

  Future<void> _editNotes(OrderModel order) async {
    var notes = order.notes;
    final value = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Edit internal notes'),
        content: TextFormField(
          initialValue: notes,
          maxLength: 2000,
          maxLines: 5,
          onChanged: (value) => notes = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, notes),
            child: const Text('Save notes'),
          ),
        ],
      ),
    );
    if (mounted && value != null) {
      await _submitOrderAction(order, 'notes', {'notes': value});
    }
  }

  Future<void> _confirmBulkOperation(
    OrderModel order,
    String action,
    List<OrderItem> items, {
    required String title,
  }) async {
    if (items.isEmpty) return;
    final ids =
        items.map((e) => e.itemOrderId).where((id) => id.isNotEmpty).toList();
    if (ids.isEmpty) return;
    String reason = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in items)
                  Text('${entry.quantity} × ${entry.title}'),
                if (action == 'CANCEL') ...[
                  const SizedBox(height: 10),
                  TextField(
                    maxLength: 1000,
                    decoration:
                        const InputDecoration(labelText: 'Reason (optional)'),
                    onChanged: (value) => reason = value,
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(title),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final operation = action == 'CANCEL' ? 'cancel' : 'fulfillments';
    await _submitOrderAction(order, operation, {
      'itemOrderIds': ids,
      if (operation == 'fulfillments') 'action': action,
      if (reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
  }

  Future<void> _confirmItemOperation(
    OrderModel order,
    OrderItem item,
    String action,
  ) async {
    final title = _availableActions(order, item)[action];
    if (title == null) return;
    final group = action == 'DELIVER'
        ? order.fulfillments
            .where((entry) =>
                entry['status'] == 'DISPATCHED' &&
                (entry['itemOrderIds'] as List?)?.contains(item.itemOrderId) ==
                    true)
            .firstOrNull
        : null;
    final ids = group == null
        ? [item.itemOrderId]
        : order.items
            .where((entry) =>
                (group['itemOrderIds'] as List).contains(entry.itemOrderId) &&
                entry.itemStatus == 'DISPATCHED')
            .map((entry) => entry.itemOrderId)
            .toList();
    String reason = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final entry in order.items
                    .where((entry) => ids.contains(entry.itemOrderId)))
                  Text('${entry.quantity} × ${entry.title}'),
                if (action == 'REFUND')
                  const Text(
                    'This records an approved manual bank-transfer refund in the offline refund ledger (no Razorpay refund API call is made).',
                  ),
                if (!['CONFIRM', 'DELIVER'].contains(action))
                  TextField(
                    maxLength: 1000,
                    decoration:
                        const InputDecoration(labelText: 'Reason (optional)'),
                    onChanged: (value) => reason = value,
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(title),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final operation = switch (action) {
      'CONFIRM' || 'DELIVER' => 'fulfillments',
      'CANCEL' => 'cancel',
      'REFUND' => 'refunds',
      _ => 'returns',
    };
    await _submitOrderAction(order, operation, {
      'itemOrderIds': ids,
      if (operation == 'returns' || operation == 'fulfillments')
        'action': action,
      if (reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
  }

  Widget _buildSummaryRow(
    String label,
    String value,
    bool isDark, {
    Color? color,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color ??
                  (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _runOfflineMutation(
    Future<void> Function() action,
    String successMessage,
  ) async {
    if (_saving) return;
    final bloc = context.read<OrderBloc>();
    setState(() {
      _saving = true;
      _actionError = null;
    });
    try {
      await action();
      if (!bloc.isClosed) bloc.add(const LoadOrders(refresh: true));
      if (!mounted) return;
      await _loadDetail();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(successMessage),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _cancelOrderWithoutActiveShipment(OrderModel order) async {
    final ids = order.items.map((item) => item.itemOrderId).toSet();
    final openCases = _cases.where((entry) =>
        entry['caseType'] == 'CANCELLATION' &&
        entry['status'] == 'SUPPORT_CONTACTED').toList();
    if (openCases.any((entry) {
      final selected = (entry['itemOrderIds'] as List?)?.toSet() ?? {};
      return selected.length != ids.length || !selected.containsAll(ids);
    })) {
      setState(() => _actionError =
          'Review the existing item cancellation in Offline Cases before cancelling the full order.');
      return;
    }

    String channel = 'PHONE';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Cancel entire order?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cancel all ${ids.length} items on ${order.orderNumber}.'),
            const Text('Any refund is handled separately.'),
            if (openCases.isEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: channel,
                decoration: const InputDecoration(labelText: 'Customer contacted via'),
                items: const [
                  DropdownMenuItem(value: 'PHONE', child: Text('Phone')),
                  DropdownMenuItem(value: 'EMAIL', child: Text('Email')),
                  DropdownMenuItem(value: 'WHATSAPP', child: Text('WhatsApp')),
                ],
                onChanged: (value) => channel = value ?? 'PHONE',
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Keep order'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Cancel entire order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(() async {
      Map<dynamic, dynamic> supportCase;
      if (openCases.isEmpty) {
        final response = await repo.createOfflineCase(order.id, {
          'caseType': 'CANCELLATION',
          'reasonCode': 'CUSTOMER_REQUEST',
          'supportChannel': channel,
          'itemOrderIds': ids.toList(),
        });
        final data = response['data'];
        if (data is! Map || data['caseId'] is! String) {
          await _loadDetail();
          throw StateError('Refresh the order and check Offline Cases before retrying.');
        }
        supportCase = data;
      } else {
        supportCase = openCases.first;
      }

      try {
        await repo.transitionOfflineCase(order.id, supportCase['caseId'].toString(), {
          'nextStatus': 'CANCEL_APPROVED',
          if (supportCase['version'] is int) 'version': supportCase['version'],
        });
      } catch (_) {
        if (mounted) await _loadDetail();
        rethrow;
      }
    }, 'Order cancelled.');
  }

  Future<void> _openCreateOfflineCaseDialog(OrderModel order) async {
    String caseType = 'CANCELLATION';
    String reasonCode = 'CUSTOMER_REQUEST';
    String supportChannel = 'PHONE';
    String notes = '';
    String receiptAt = '';
    bool allowException = false;
    String exceptionReason = '';
    final selectedIds = <String>{
      if (order.items.isNotEmpty) order.items.first.itemOrderId,
    };

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Create Offline Support Case'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: caseType,
                    decoration: const InputDecoration(labelText: 'Case Type'),
                    items: const [
                      DropdownMenuItem(
                          value: 'CANCELLATION', child: Text('Cancellation')),
                      DropdownMenuItem(value: 'RETURN', child: Text('Return')),
                      DropdownMenuItem(
                          value: 'EXCHANGE', child: Text('Exchange')),
                    ],
                    onChanged: (value) {
                      if (value != null) setDialogState(() => caseType = value);
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: reasonCode,
                    decoration: const InputDecoration(labelText: 'Reason Code'),
                    items: const [
                      DropdownMenuItem(
                          value: 'CUSTOMER_REQUEST',
                          child: Text('Customer Request')),
                      DropdownMenuItem(
                          value: 'DAMAGED_DEFECTIVE',
                          child: Text('Damaged / Defective (48h)')),
                      DropdownMenuItem(
                          value: 'NOT_AS_SHOWN',
                          child: Text('Not As Shown (24h)')),
                      DropdownMenuItem(
                          value: 'WRONG_ITEM', child: Text('Wrong Item')),
                      DropdownMenuItem(
                          value: 'CARRIER_RETURN',
                          child: Text('Carrier Return')),
                      DropdownMenuItem(
                          value: 'ADMIN_EXCEPTION',
                          child: Text('Admin Exception')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => reasonCode = value);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: supportChannel,
                    decoration:
                        const InputDecoration(labelText: 'Support Channel'),
                    items: const [
                      DropdownMenuItem(value: 'PHONE', child: Text('Phone')),
                      DropdownMenuItem(
                          value: 'WHATSAPP', child: Text('WhatsApp')),
                      DropdownMenuItem(value: 'EMAIL', child: Text('Email')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => supportChannel = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  const Text('Items',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                  for (final item in order.items)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: selectedIds.contains(item.itemOrderId),
                      title: Text(
                          '${item.quantity} × ${item.title} (${item.itemStatus})'),
                      onChanged: (checked) {
                        setDialogState(() {
                          if (checked == true) {
                            selectedIds.add(item.itemOrderId);
                          } else {
                            selectedIds.remove(item.itemOrderId);
                          }
                        });
                      },
                    ),
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Customer Reported Receipt ISO (optional)',
                      hintText: '2026-12-03T09:00:00Z',
                    ),
                    onChanged: (value) => receiptAt = value,
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: allowException,
                    title:
                        const Text('Allow Policy Exception (Admin Override)'),
                    onChanged: (checked) {
                      setDialogState(() => allowException = checked == true);
                    },
                  ),
                  if (allowException)
                    TextField(
                      decoration: const InputDecoration(
                          labelText: 'Exception Reason *'),
                      onChanged: (value) => exceptionReason = value,
                    ),
                  TextField(
                    maxLength: 1000,
                    decoration:
                        const InputDecoration(labelText: 'Notes (optional)'),
                    onChanged: (value) => notes = value,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selectedIds.isEmpty
                  ? null
                  : () => Navigator.pop(dialog, true),
              child: const Text('Create Case'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.createOfflineCase(order.id, {
        'caseType': caseType,
        'reasonCode': reasonCode,
        'supportChannel': supportChannel,
        'itemOrderIds': selectedIds.toList(),
        if (receiptAt.trim().isNotEmpty)
          'customerReportedReceiptAt': receiptAt.trim(),
        if (allowException) 'adminExceptionGranted': true,
        if (exceptionReason.trim().isNotEmpty)
          'adminExceptionReason': exceptionReason.trim(),
        if (notes.trim().isNotEmpty) 'reasonNotes': notes.trim(),
      }),
      'Offline case created.',
    );
  }

  Future<void> _openTransitionCaseDialog(
    OrderModel order,
    Map<String, dynamic> offlineCase,
  ) async {
    final isNewCancellation = offlineCase['caseType'] == 'CANCELLATION' &&
        offlineCase['status'] == 'SUPPORT_CONTACTED';
    String nextStatus = isNewCancellation ? 'CANCEL_APPROVED' : 'RETURN_APPROVED';
    String hubLocation = 'Company Central Hub';
    final hubLocationCtrl = TextEditingController(text: hubLocation);
    String manifestReference = '';
    String notes = '';
    bool unused = true;
    bool undamaged = true;
    bool originalPackaging = true;
    bool invoiceIncluded = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Transition ${offlineCase['caseId']}'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: nextStatus,
                    decoration: const InputDecoration(labelText: 'Next Status'),
                    items: isNewCancellation
                        ? const [
                            DropdownMenuItem(
                                value: 'CANCEL_APPROVED',
                                child: Text('Approve cancellation')),
                            DropdownMenuItem(
                                value: 'CANCEL_REJECTED',
                                child: Text('Reject cancellation')),
                          ]
                        : const [
                      DropdownMenuItem(
                          value: 'RETURN_APPROVED',
                          child: Text('RETURN_APPROVED')),
                      DropdownMenuItem(
                          value: 'RETURN_REJECTED',
                          child: Text('RETURN_REJECTED')),
                      DropdownMenuItem(
                          value: 'MANIFEST_ISSUED',
                          child: Text('MANIFEST_ISSUED')),
                      DropdownMenuItem(
                          value: 'PARCEL_RECEIVED',
                          child: Text('PARCEL_RECEIVED')),
                      DropdownMenuItem(
                          value: 'INSPECTION_APPROVED',
                          child: Text('INSPECTION_APPROVED')),
                      DropdownMenuItem(
                          value: 'INSPECTION_REJECTED',
                          child: Text('INSPECTION_REJECTED')),
                      DropdownMenuItem(
                          value: 'EXCHANGE_APPROVED',
                          child: Text('EXCHANGE_APPROVED')),
                      DropdownMenuItem(
                          value: 'EXCHANGE_REJECTED',
                          child: Text('EXCHANGE_REJECTED')),
                      DropdownMenuItem(value: 'CLOSED', child: Text('CLOSED')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => nextStatus = value);
                      }
                    },
                  ),
                  if (nextStatus == 'MANIFEST_ISSUED') ...[
                    TextField(
                      decoration: const InputDecoration(
                          labelText: 'Company Hub Location'),
                      controller: hubLocationCtrl,
                      onChanged: (value) => hubLocation = value,
                    ),
                    TextField(
                      decoration: const InputDecoration(
                          labelText: 'Manifest / AWB Reference *'),
                      onChanged: (value) => manifestReference = value,
                    ),
                  ],
                  if (nextStatus == 'RETURN_APPROVED') ...[
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: unused,
                      title: const Text('Unused'),
                      onChanged: (v) =>
                          setDialogState(() => unused = v == true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: undamaged,
                      title: const Text('Undamaged'),
                      onChanged: (v) =>
                          setDialogState(() => undamaged = v == true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: originalPackaging,
                      title: const Text('Original Packaging'),
                      onChanged: (v) =>
                          setDialogState(() => originalPackaging = v == true),
                    ),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: invoiceIncluded,
                      title: const Text('Invoice Included'),
                      onChanged: (v) =>
                          setDialogState(() => invoiceIncluded = v == true),
                    ),
                  ],
                  TextField(
                    maxLength: 1000,
                    decoration:
                        const InputDecoration(labelText: 'Notes (optional)'),
                    onChanged: (value) => notes = value,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Apply Transition'),
            ),
          ],
        ),
      ),
    );
    hubLocationCtrl.dispose();
    if (confirmed != true || !mounted) return;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.transitionOfflineCase(
        order.id,
        offlineCase['caseId'].toString(),
        {
          'nextStatus': nextStatus,
          if (nextStatus == 'MANIFEST_ISSUED') ...{
            'hubLocation': hubLocation.trim().isEmpty
                ? 'Company Central Hub'
                : hubLocation.trim(),
            'manifestReference': manifestReference.trim(),
          },
          if (nextStatus == 'RETURN_APPROVED')
            'returnCondition': {
              'unused': unused,
              'undamaged': undamaged,
              'originalPackaging': originalPackaging,
              'invoiceIncluded': invoiceIncluded,
            },
          if (notes.trim().isNotEmpty) 'note': notes.trim(),
        },
      ),
      'Offline case updated.',
    );
  }

  Future<void> _openKycChecklistDialog(
    OrderModel order,
    Map<String, dynamic> offlineCase,
  ) async {
    final existing = offlineCase['kycChecklist'] is Map
        ? Map<String, dynamic>.from(offlineCase['kycChecklist'] as Map)
        : <String, dynamic>{};
    bool verifiedExternally = existing['verifiedExternally'] == true;
    String externalReference = (existing['externalReference'] ?? '').toString();
    String notes = (existing['notes'] ?? '').toString();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('KYC Checklist · ${offlineCase['caseId']}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Store verification flags only. Never enter Aadhaar, PAN, cheque/passbook images, bank account numbers, or IFSC codes.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: verifiedExternally,
                  title: const Text(
                      'Customer Identity & Bank Ownership Verified Externally'),
                  onChanged: (v) =>
                      setDialogState(() => verifiedExternally = v == true),
                ),
                TextFormField(
                  initialValue: externalReference,
                  decoration: const InputDecoration(
                      labelText: 'External Verification Ref (optional)'),
                  onChanged: (v) => externalReference = v,
                ),
                TextFormField(
                  initialValue: notes,
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)'),
                  onChanged: (v) => notes = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Save Checklist'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.updateCaseKycChecklist(
        order.id,
        offlineCase['caseId'].toString(),
        {
          'verifiedExternally': verifiedExternally,
          if (externalReference.trim().isNotEmpty)
            'externalReference': externalReference.trim(),
          if (notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      ),
      'KYC checklist saved.',
    );
  }

  Future<void> _openRecordOfflineCollectionDialog(OrderModel order) async {
    String kind = order.paymentMethod == 'PARTIAL' ? 'PARTIAL_BALANCE' : 'COD';
    String amountRupees = '';
    String reference = '';
    String notes = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Record Offline Collection'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  decoration:
                      const InputDecoration(labelText: 'Collection Kind'),
                  items: const [
                    DropdownMenuItem(value: 'COD', child: Text('COD')),
                    DropdownMenuItem(
                        value: 'PARTIAL_BALANCE',
                        child: Text('Partial COD Balance')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => kind = v);
                  },
                ),
                TextField(
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'Collected Amount (INR)'),
                  onChanged: (v) => amountRupees = v,
                ),
                TextField(
                  decoration: const InputDecoration(
                      labelText: 'Courier / Receipt Ref (optional)'),
                  onChanged: (v) => reference = v,
                ),
                TextField(
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)'),
                  onChanged: (v) => notes = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Record Collection'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final parsed = double.tryParse(amountRupees.trim()) ?? 0;
    if (parsed <= 0) return;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.recordOfflineCollection(order.id, {
        'collectionType': kind,
        'amount': parsed,
        if (reference.trim().isNotEmpty) 'reference': reference.trim(),
        if (notes.trim().isNotEmpty) 'notes': notes.trim(),
      }),
      'Offline collection recorded.',
    );
  }

  Future<void> _openApproveManualRefundDialog(OrderModel order) async {
    final eligibleCases = _cases.where((entry) {
      final type = entry['caseType']?.toString();
      final status = entry['status']?.toString();
      return (type == 'CANCELLATION' && status == 'CANCEL_APPROVED') ||
          (type == 'RETURN' && status == 'INSPECTION_APPROVED');
    }).toList();
    String? caseId = eligibleCases.isNotEmpty
        ? eligibleCases.first['caseId']?.toString()
        : null;
    String reasonCode = 'CUSTOMER_REQUEST';
    String amountRupees = '';
    String notes = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Approve Manual Bank Refund'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (eligibleCases.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: caseId,
                    decoration: const InputDecoration(
                        labelText:
                            'Approved Cancellation or Inspected Return Case'),
                    items: [
                      for (final entry in eligibleCases)
                        DropdownMenuItem<String>(
                          value: entry['caseId']?.toString(),
                          child:
                              Text('${entry['caseId']} (${entry['status']})'),
                        ),
                    ],
                    onChanged: (v) => setDialogState(() => caseId = v),
                  ),
                DropdownButtonFormField<String>(
                  initialValue: reasonCode,
                  decoration: const InputDecoration(labelText: 'Reason Code'),
                  items: const [
                    DropdownMenuItem(
                        value: 'CUSTOMER_REQUEST',
                        child: Text('Customer Request')),
                    DropdownMenuItem(
                        value: 'DAMAGED_DEFECTIVE',
                        child: Text('Damaged / Defective')),
                    DropdownMenuItem(
                        value: 'NOT_AS_SHOWN', child: Text('Not As Shown')),
                    DropdownMenuItem(
                        value: 'WRONG_ITEM', child: Text('Wrong Item')),
                    DropdownMenuItem(
                        value: 'LATE_PAYMENT', child: Text('Late Payment')),
                    DropdownMenuItem(
                        value: 'ADMIN_EXCEPTION',
                        child: Text('Admin Exception')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => reasonCode = v);
                  },
                ),
                TextField(
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText:
                        'Gross Refund Amount INR (optional, defaults to eligible balance)',
                  ),
                  onChanged: (v) => amountRupees = v,
                ),
                TextField(
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)'),
                  onChanged: (v) => notes = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed:
                  caseId == null ? null : () => Navigator.pop(dialog, true),
              child: const Text('Approve Manual Refund'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final parsed = double.tryParse(amountRupees.trim());
    final amountPaise =
        parsed != null && parsed > 0 ? (parsed * 100).round() : null;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.approveManualRefund(order.id, {
        'caseId': caseId,
        'reasonCode': reasonCode,
        if (amountPaise != null) 'amountPaise': amountPaise,
        if (notes.trim().isNotEmpty) 'notes': notes.trim(),
      }),
      'Manual refund approved in ledger.',
    );
  }

  Future<void> _openUpdateTransferDialog(
    OrderModel order,
    Map<String, dynamic> entry,
  ) async {
    String status = 'BANK_TRANSFER_COMPLETED';
    String bankTransferReference = '';
    String failureReason = '';
    String notes = '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Update Transfer · ${entry['refundLedgerId']}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration:
                      const InputDecoration(labelText: 'Transfer Status'),
                  items: const [
                    DropdownMenuItem(
                      value: 'BANK_TRANSFER_PENDING',
                      child: Text('BANK_TRANSFER_PENDING'),
                    ),
                    DropdownMenuItem(
                      value: 'BANK_TRANSFER_COMPLETED',
                      child: Text('BANK_TRANSFER_COMPLETED'),
                    ),
                    DropdownMenuItem(
                      value: 'BANK_TRANSFER_FAILED',
                      child: Text('BANK_TRANSFER_FAILED'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => status = v);
                  },
                ),
                if (status != 'BANK_TRANSFER_FAILED')
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'UTR / Bank Transfer Reference',
                    ),
                    onChanged: (v) => bankTransferReference = v,
                  ),
                if (status == 'BANK_TRANSFER_FAILED')
                  TextField(
                    decoration:
                        const InputDecoration(labelText: 'Failure Reason'),
                    onChanged: (v) => failureReason = v,
                  ),
                TextField(
                  decoration:
                      const InputDecoration(labelText: 'Notes (optional)'),
                  onChanged: (v) => notes = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Save Transfer Status'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.updateManualRefundTransfer(
        order.id,
        entry['refundLedgerId'].toString(),
        {
          'status': status,
          if (bankTransferReference.trim().isNotEmpty)
            'bankTransferReference': bankTransferReference.trim(),
          if (failureReason.trim().isNotEmpty)
            'failureReason': failureReason.trim(),
          if (notes.trim().isNotEmpty) 'notes': notes.trim(),
        },
      ),
      'Manual refund transfer updated.',
    );
  }

  Widget _buildOfflineCasesAndLedgerCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    ThemeState themeState,
    Color primaryColor,
  ) {
    final offlineCollectedPaise =
        (_caseOrderSummary['offlineCollectedPaise'] as num?)?.toInt() ?? 0;
    final totalPaidPaise =
        (_caseOrderSummary['totalPaidPaise'] as num?)?.toInt() ?? 0;
    final manualRefundApprovedPaise =
        (_caseOrderSummary['manualRefundApprovedPaise'] as num?)?.toInt() ?? 0;
    final manualRefundCompletedPaise =
        (_caseOrderSummary['manualRefundCompletedPaise'] as num?)?.toInt() ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141A17) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(Icons.support_agent_rounded,
                      size: 18, color: primaryColor),
                  const SizedBox(width: 8),
                  const Text(
                    'Offline Cases & Manual Refund Ledger',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _openCreateOfflineCaseDialog(order),
                    icon: const Icon(Icons.add_task_rounded, size: 16),
                    label: const Text('New Offline Case'),
                  ),
                  if (order.status != OrderStatus.cancelled &&
                      (order.paymentMethod == 'COD' ||
                          order.paymentMethod == 'PARTIAL'))
                    OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () => _openRecordOfflineCollectionDialog(order),
                      icon: const Icon(Icons.payments_outlined, size: 16),
                      label: const Text('Record Offline Collection'),
                    ),
                  FilledButton.icon(
                    onPressed: _saving ||
                            totalPaidPaise <= 0 ||
                            !_cases.any((entry) {
                              final type = entry['caseType']?.toString();
                              final status = entry['status']?.toString();
                              return (type == 'CANCELLATION' &&
                                      status == 'CANCEL_APPROVED') ||
                                  (type == 'RETURN' &&
                                      status == 'INSPECTION_APPROVED');
                            })
                        ? null
                        : () => _openApproveManualRefundDialog(order),
                    icon: const Icon(Icons.account_balance_outlined, size: 16),
                    label: const Text('Approve Manual Refund'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildPill(
                'TOTAL PAID: ${AppFormatters.formatCurrency(totalPaidPaise / 100)}',
                const Color(0xFF10B981),
              ),
              _buildPill(
                'OFFLINE COLLECTED: ${AppFormatters.formatCurrency(offlineCollectedPaise / 100)}',
                const Color(0xFF0EA5E9),
              ),
              _buildPill(
                'MANUAL APPROVED: ${AppFormatters.formatCurrency(manualRefundApprovedPaise / 100)}',
                const Color(0xFFF59E0B),
              ),
              _buildPill(
                'MANUAL COMPLETED: ${AppFormatters.formatCurrency(manualRefundCompletedPaise / 100)}',
                const Color(0xFF8B5CF6),
              ),
            ],
          ),
          if (_orderDetail.state.cases.error != null)
            TextButton.icon(
                onPressed: _loadingDetail || _saving ? null : _loadDetail,
                icon: const Icon(Icons.refresh),
                label:
                    const Text('Order cases and refunds unavailable. Retry')),
          if (_loadingCases) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 14),
          const Text(
            'OFFLINE CASES',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 8),
          if (_cases.isEmpty)
            const Text(
              'No offline support cases recorded for this order.',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            )
          else
            for (final c in _cases)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildPill(
                          '${c['caseType']} · ${c['status']}',
                          primaryColor,
                        ),
                        Text(
                          '${c['caseId']} · ${c['reasonCode']} · ${c['supportChannel'] ?? ''}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => _openKycChecklistDialog(order, c),
                          child: const Text('KYC Checklist'),
                        ),
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => _openTransitionCaseDialog(order, c),
                          child: const Text('Transition'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          const SizedBox(height: 14),
          const Text(
            'MANUAL BANK-TRANSFER REFUND LEDGER',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 8),
          if (_manualRefunds.isEmpty)
            const Text(
              'No manual bank-transfer refunds recorded yet.',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            )
          else
            for (final entry in _manualRefunds)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildPill(
                          (entry['status'] ?? '').toString(),
                          entry['status'] == 'BANK_TRANSFER_COMPLETED'
                              ? const Color(0xFF10B981)
                              : const Color(0xFF8B5CF6),
                        ),
                        Text(
                          '${entry['refundLedgerId']} · Net ${AppFormatters.formatCurrency((((entry['netRefundPaise'] as num?) ?? 0) / 100))}'
                          '${entry['bankTransferReference'] != null ? ' · UTR: ${entry['bankTransferReference']}' : ''}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    if (entry['status'] != 'BANK_TRANSFER_COMPLETED')
                      TextButton(
                        onPressed: _saving
                            ? null
                            : () => _openUpdateTransferDialog(order, entry),
                        child: const Text('Update Transfer'),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  String _generateClientUuidV4() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String h(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${h(0, 4)}-${h(4, 6)}-${h(6, 8)}-${h(8, 10)}-${h(10, 16)}';
  }

  Future<void> _openBookShipmentDialog(OrderModel order) async {
    String provider = 'VELOCITY';
    String courierId = '';
    final formKey = GlobalKey<FormState>();
    final measurements = <String, String>{};
    const measurementLabels = {
      'weightKg': 'Packed weight (g)',
      'lengthCm': 'Box length (cm)',
      'breadthCm': 'Box width (cm)',
      'heightCm': 'Box height (cm)',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Book Carrier Shipment'),
          scrollable: true,
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: provider,
                    decoration: const InputDecoration(labelText: 'Provider'),
                    items: const [
                      DropdownMenuItem(
                          value: 'SHIPROCKET', child: Text('Shiprocket')),
                      DropdownMenuItem(
                          value: 'VELOCITY', child: Text('Velocity')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => provider = v);
                    },
                  ),
                  TextField(
                    decoration: const InputDecoration(
                        labelText: 'Courier / Carrier ID (optional)'),
                    onChanged: (v) => courierId = v,
                  ),
                  for (final entry in measurementLabels.entries)
                    if (provider == 'VELOCITY' || entry.key == 'weightKg')
                      TextFormField(
                        key: ValueKey(entry.key),
                        initialValue: measurements[entry.key],
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: provider == 'VELOCITY'
                              ? entry.value
                              : '${entry.value} (optional)',
                        ),
                        onChanged: (value) => measurements[entry.key] = value,
                        validator: (value) {
                          final input = value?.trim() ?? '';
                          if (input.isEmpty && provider != 'VELOCITY') return null;
                          final number = double.tryParse(input);
                          if (number == null || !number.isFinite || number <= 0) {
                            return 'Enter a number greater than 0';
                          }
                          return null;
                        },
                      ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() == true) {
                  Navigator.pop(dialog, true);
                }
              },
              child: const Text('Book Shipment'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final package = <String, double>{
      for (final entry in measurements.entries)
        if (entry.value.trim().isNotEmpty &&
            (provider == 'VELOCITY' || entry.key == 'weightKg'))
          entry.key: double.parse(entry.value.trim()) /
              (entry.key == 'weightKg' ? 1000 : 1),
    };
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.bookShipment(order.id, {
        'idempotencyKey': _generateClientUuidV4(),
        'provider': provider,
        if (courierId.trim().isNotEmpty) 'courierId': courierId.trim(),
        if (package.isNotEmpty) 'package': package,
      }),
      'Shipment booking submitted.',
    );
  }

  Future<void> _openDeliveryExceptionDialog(
    OrderModel order,
    Map<String, dynamic> op,
  ) async {
    String canonicalStatus = 'DELIVERY_ISSUE';
    String note = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text('Delivery Exception / Resume · ${op['operationId']}'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: canonicalStatus,
                  decoration:
                      const InputDecoration(labelText: 'Canonical Status'),
                  items: const [
                    DropdownMenuItem(
                        value: 'DELIVERY_ISSUE', child: Text('DELIVERY_ISSUE')),
                    DropdownMenuItem(
                        value: 'SHIPPED', child: Text('SHIPPED (Resume)')),
                    DropdownMenuItem(
                        value: 'OUT_FOR_DELIVERY',
                        child: Text('OUT_FOR_DELIVERY')),
                    DropdownMenuItem(
                        value: 'DELIVERED', child: Text('DELIVERED')),
                    DropdownMenuItem(
                        value: 'RETURN_TO_ORIGIN',
                        child: Text('RETURN_TO_ORIGIN')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => canonicalStatus = v);
                  },
                ),
                TextField(
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: 'Reason / Note'),
                  onChanged: (v) => note = v,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Save Status'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final repo = context.read<OrderBloc>().repository;
    await _runOfflineMutation(
      () => repo.recordDeliveryException(
        order.id,
        op['operationId'].toString(),
        {
          'canonicalStatus': canonicalStatus,
          if (note.trim().isNotEmpty) 'note': note.trim(),
        },
      ),
      'Tracking status updated.',
    );
  }

  Widget _buildShipmentOperationsCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    Color primaryColor,
  ) {
    final customerTracking = _shipmentsData['customerTracking'] is Map
        ? Map<String, dynamic>.from(_shipmentsData['customerTracking'] as Map)
        : const <String, dynamic>{};
    final trackingState = _shipmentsData['trackingState'] is Map
        ? Map<String, dynamic>.from(_shipmentsData['trackingState'] as Map)
        : const <String, dynamic>{};
    final operations = ((_shipmentsData['operations'] as List?) ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    bool isVelocityWarehouseFailure(Map<String, dynamic> operation) =>
        operation['provider'] == 'VELOCITY' &&
        operation['bookingState'] == 'FAILED' &&
        operation['lastErrorCode'] == 'VELOCITY_WAREHOUSE_REQUIRED';

    final currentOperations = <Map<String, dynamic>>[];
    final earlierBookingFailures = <Map<String, dynamic>>[];
    var hasNewerVelocityShipment = false;
    // Shipment operations arrive newest first.
    for (final operation in operations) {
      if (hasNewerVelocityShipment && isVelocityWarehouseFailure(operation)) {
        earlierBookingFailures.add(operation);
      } else {
        currentOperations.add(operation);
      }
      if (operation['provider'] == 'VELOCITY' &&
          const {'BOOKED', 'CANCELLED'}.contains(operation['bookingState'])) {
        hasNewerVelocityShipment = true;
      }
    }
    final hasActiveVelocityBooking = operations.any((operation) =>
        operation['provider'] == 'VELOCITY' &&
        const {'BOOKING', 'BOOKED', 'UNCERTAIN'}
            .contains(operation['bookingState']));
    final repo = context.read<OrderBloc>().repository;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141A17) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(Icons.local_shipping_outlined,
                      size: 18, color: primaryColor),
                  const SizedBox(width: 8),
                  const Text(
                    'Carrier Shipment Operations & Tracking',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: _saving || hasActiveVelocityBooking ||
                        order.status == OrderStatus.cancelled
                    ? null
                    : () => _openBookShipmentDialog(order),
                icon: const Icon(Icons.add_box_outlined, size: 16),
                label: const Text('Book Shipment'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildPill(
                'CUSTOMER STATUS: ${customerTracking['status'] ?? 'ORDER_PLACED'} (${customerTracking['label'] ?? 'Order Placed'})',
                const Color(0xFF10B981),
              ),
              if (trackingState['lastRawStatus'] != null)
                _buildPill(
                  'RAW PROVIDER STATUS: ${trackingState['lastRawStatus']}',
                  const Color(0xFF0EA5E9),
                ),
              if (trackingState['reviewRequired'] == true)
                _buildPill(
                  'UNKNOWN STATUS REVIEW REQUIRED',
                  const Color(0xFFEF4444),
                ),
            ],
          ),
          if (_orderDetail.state.shipments.error != null)
            TextButton.icon(
                onPressed: _loadingDetail || _saving ? null : _loadDetail,
                icon: const Icon(Icons.refresh),
                label: const Text('Shipment details unavailable. Retry')),
          if (_loadingShipments) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 12),
          if (operations.isEmpty)
            const Text(
              'No provider shipment operations recorded for this order.',
              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            )
          else
            for (final op in currentOperations)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _buildPill(
                          '${op['provider']} · ${op['bookingState']}',
                          op['bookingState'] == 'BOOKED'
                              ? const Color(0xFF10B981)
                              : op['bookingState'] == 'UNCERTAIN'
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFFEF4444),
                        ),
                        if (op['awbCode'] != null)
                          Text('AWB: ${op['awbCode']}',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w700)),
                        if (op['carrier'] != null)
                          Text('Carrier: ${op['carrier']}',
                              style: const TextStyle(fontSize: 12)),
                        Text('Label: ${op['labelStatus'] ?? 'NOT_REQUESTED'}',
                            style: const TextStyle(fontSize: 12)),
                        Text(
                            op['provider'] == 'VELOCITY' &&
                                    op['lastRawStatus'] == 'ready_for_pickup' &&
                                    op['pickupStatus'] == 'NOT_REQUESTED'
                                ? 'Pickup: Ready for pickup'
                                : 'Pickup: ${op['pickupStatus'] ?? 'NOT_REQUESTED'}',
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                    if (op['lastErrorMessage'] != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Provider Note (${op['lastErrorCode'] ?? 'ERROR'}): ${op['lastErrorMessage']}',
                        style: const TextStyle(
                            fontSize: 11.5, color: Color(0xFFEF4444)),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (!isVelocityWarehouseFailure(op))
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _runOfflineMutation(
                                      () => repo.reconcileShipment(order.id,
                                          op['operationId'].toString()),
                                      'Shipment reconciled.',
                                    ),
                            child: const Text('Reconcile'),
                          ),
                        if (op['bookingState'] == 'BOOKED' &&
                            op['provider'] == 'SHIPROCKET') ...[
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _runOfflineMutation(
                                      () => repo.generateShipmentLabel(order.id,
                                          op['operationId'].toString()),
                                      'Shipping label generated.',
                                    ),
                            child: const Text('Label'),
                          ),
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _runOfflineMutation(
                                      () => repo.scheduleShipmentPickup(
                                          order.id,
                                          op['operationId'].toString(),
                                          const {}),
                                      'Pickup scheduled.',
                                    ),
                            child: const Text('Schedule Pickup'),
                          ),
                        ],
                        if (op['bookingState'] == 'BOOKED') ...[
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _runOfflineMutation(
                                      () => repo.syncShipmentTracking(order.id,
                                          op['operationId'].toString()),
                                      'Tracking synced.',
                                    ),
                            child: const Text('Sync Tracking'),
                          ),
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => _openDeliveryExceptionDialog(order, op),
                            child: const Text('Exception / Resume'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
          if (earlierBookingFailures.isNotEmpty)
            Material(
              type: MaterialType.transparency,
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: const Text('Earlier booking failures'),
                children: [
                  for (final failure in earlierBookingFailures)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Velocity warehouse configuration'),
                      subtitle: Text((failure['lastErrorMessage'] ??
                              failure['lastErrorCode'])
                          .toString()),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
