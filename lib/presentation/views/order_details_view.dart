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
  final Stream<String>? refreshSignals;

  const OrderDetailsView(
      {super.key,
      required this.orderId,
      this.initialOrder,
      this.refreshSignals});

  @override
  Widget build(BuildContext context) => BlocProvider(
        key: ValueKey(orderId),
        create: (context) => OrderDetailCubit(
            context.read<OrderBloc>().repository, orderId, initialOrder,
            refreshSignals: refreshSignals)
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
  bool get _loadingShipments => _orderDetail.state.shipments.loading;
  Map<String, dynamic> get _shipmentsData => _orderDetail.state.shipments.data;

  Future<void> _loadDetail() {
    setState(() => _actionError = null);
    return _orderDetail.load();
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
      case 'prepaid':
      case 'partially_paid':
        return const Color(0xFF10B981);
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
                final isCompact = maxW < 900;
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
        !_loadingShipments &&
        _orderDetail.state.shipments.error == null &&
        _shipmentsData['canCancelOrder'] == true &&
        order.status != OrderStatus.cancelled;
    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (cancellable)
          OutlinedButton.icon(
            onPressed:
                _saving ? null : () => _cancelOrderWithoutActiveShipment(order),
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
                          label: 'Order: ${order.adminOrderStatusLabel}',
                        ),
                        if (order.courierStatus == 'CANCELLED')
                          _buildStatusBadge(
                            OrderStatus.cancelled,
                            label: 'Shipment cancelled',
                          ),
                        _buildPill(
                          order.paymentStatus.isNotEmpty
                              ? 'Payment: ${order.paymentStatusLabel}'
                              : 'Payment: Pending',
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
                    ? order.paymentMethodLabel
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
    final productCostKnown =
        order.items.every((item) => item.unitCostPrice != null);
    final productCost = order.items.fold<double>(
      0,
      (sum, item) => sum + (item.unitCostPrice ?? 0) * item.quantity,
    );
    final chargeShipments =
        _orderDetail.state.shipmentCharges.data['shipments'] as List? ??
            const [];
    double chargeFor(String eventType) => chargeShipments
        .whereType<Map>()
        .expand((shipment) => (shipment['charges'] as List? ?? const []))
        .whereType<Map>()
        .where((charge) => charge['eventType'] == eventType)
        .fold<double>(
          0,
          (sum, charge) =>
              sum + ((charge['amountWithGst'] as num?)?.toDouble() ?? 0),
        );
    final carrierShipping = chargeFor('shipment_debit');
    final carrierCodFee = chargeFor('shipment_cod_debit');
    final courierCost = chargeShipments.isNotEmpty
        ? carrierShipping + carrierCodFee
        : order.providerDeliveryCost;
    final grossProfit = order.totalAmount - productCost - courierCost;
    final profitMargin =
        order.totalAmount > 0 ? grossProfit / order.totalAmount * 100 : 0.0;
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
          if (chargeShipments.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildSummaryRow(
              'Carrier shipping',
              AppFormatters.formatCurrency(carrierShipping),
              isDark,
              color: const Color(0xFF64748B),
            ),
            _buildSummaryRow(
              'Carrier COD fee',
              AppFormatters.formatCurrency(carrierCodFee),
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
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 8),
          _buildSummaryRow(
            'Product Cost',
            productCostKnown
                ? AppFormatters.formatCurrency(productCost)
                : 'Cost not set for every item',
            isDark,
          ),
          _buildSummaryRow(
            'Gross Profit',
            productCostKnown
                ? '${AppFormatters.formatCurrency(grossProfit)} (${profitMargin.toStringAsFixed(1)}%)'
                : 'Unavailable',
            isDark,
            color: const Color(0xFF10B981),
          ),
          _buildSummaryRow(
            'Profit Margin',
            productCostKnown
                ? '${profitMargin.toStringAsFixed(1)}%'
                : 'Unavailable',
            isDark,
            color: const Color(0xFF10B981),
          ),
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
                      'Via ${order.paymentMethodLabel} · Status: ${order.paymentStatusLabel}',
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
                    _buildPill('Payment attempt', const Color(0xFF3B82F6)),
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
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, bool isDark,
          {Color? color}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
                child: Text(label,
                    style: TextStyle(
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B)))),
            const SizedBox(width: 12),
            Flexible(
                child: Text(value,
                    textAlign: TextAlign.right,
                    style:
                        TextStyle(fontWeight: FontWeight.w700, color: color))),
          ],
        ),
      );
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

  Future<void> _cancelOrderWithoutActiveShipment(OrderModel order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text(
            'This order can be cancelled only while it is still in Velocity’s New queue. If it has no AWB, cancel it from the order menu in Velocity’s New tab; do not choose Ship. Bhandar should update from Velocity’s webhook. If it does not, use Cancel Order here again to reconcile the order.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Keep order')),
          FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Cancel order')),
        ],
      ),
    );
    if (confirmed != true || !mounted || _saving) return;
    final bloc = context.read<OrderBloc>();
    setState(() {
      _saving = true;
      _actionError = null;
    });
    try {
      await bloc.repository.cancelOrder(order.id);
      if (!bloc.isClosed) bloc.add(const LoadOrders(refresh: true));
      if (mounted) await _loadDetail();
    } catch (error) {
      if (mounted) setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _handleReturnDecision(OrderModel order, bool approve) async {
    if (!mounted || _saving) return;
    final bloc = context.read<OrderBloc>();
    setState(() {
      _saving = true;
      _actionError = null;
    });
    try {
      if (approve) {
        await bloc.repository.approveOrderReturnReversePickup(order.id);
      } else {
        await bloc.repository.rejectOrderReturn(order.id);
      }
      if (!bloc.isClosed) bloc.add(const LoadOrders(refresh: true));
      if (mounted) await _loadDetail();
    } catch (error) {
      if (mounted) setState(() => _actionError = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildShipmentOperationsCard(
    BuildContext context,
    OrderModel order,
    bool isDark,
    Color primaryColor,
  ) {
    final tracking = _shipmentsData['trackingState'] is Map
        ? Map<String, dynamic>.from(_shipmentsData['trackingState'] as Map)
        : const <String, dynamic>{};
    final operations = ((_shipmentsData['operations'] as List?) ?? const [])
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
    final charges = _orderDetail.state.shipmentCharges.data['shipments'];

    return _buildSectionCard(
      title: 'Velocity Shipment Status',
      icon: Icons.local_shipping_outlined,
      iconColor: primaryColor,
      isDark: isDark,
      themeState: context.read<ThemeBloc>().state,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_loadingShipments) const LinearProgressIndicator(),
          if (order.customerCancellationRequest != null &&
              (order.customerCancellationRequest!['status'] ?? 'NONE') !=
                  'NONE')
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade700),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer Cancellation Request: ${(order.customerCancellationRequest!['status'] == 'REQUESTED' || order.customerCancellationRequest!['status'] == 'CARRIER_CANCEL_REQUESTED') ? 'To be cancelled (${order.customerCancellationRequest!['status']})' : order.customerCancellationRequest!['status'] == 'REJECTED' ? 'Faded (Picked up / Closed)' : order.customerCancellationRequest!['status']}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if ((order.customerCancellationRequest!['reason'] ?? '')
                      .toString()
                      .isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Reason: ${order.customerCancellationRequest!['reason']}',
                      ),
                    ),
                  if ((order.customerCancellationRequest!['resolutionNote'] ?? '')
                      .toString()
                      .isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Note: ${order.customerCancellationRequest!['resolutionNote']}',
                      ),
                    ),
                ],
              ),
            ),
          if (order.customerReturnRequest != null &&
              (order.customerReturnRequest!['status'] ?? 'NONE') != 'NONE')
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade700),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Customer Return Request: ${order.customerReturnRequest!['status']}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if ((order.customerReturnRequest!['reason'] ?? '')
                      .toString()
                      .isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Reason: ${order.customerReturnRequest!['reason']}',
                      ),
                    ),
                  if ((order.customerReturnRequest!['reverseAwb'] ?? '')
                      .toString()
                      .isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Reverse AWB: ${order.customerReturnRequest!['reverseAwb']} (${order.customerReturnRequest!['reverseCarrier'] ?? 'Velocity'})',
                      ),
                    ),
                  if (order.customerReturnRequest!['status'] == 'REQUESTED')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _saving
                                ? null
                                : () => _handleReturnDecision(order, true),
                            icon: const Icon(Icons.assignment_return, size: 16),
                            label: const Text('Approve & Book Reverse Pickup'),
                          ),
                          OutlinedButton(
                            onPressed: _saving
                                ? null
                                : () => _handleReturnDecision(order, false),
                            child: const Text('Reject Return'),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (_shipmentsData['reverseTracking'] is Map)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildPill(
                'Reverse Shipment: ${(_shipmentsData['reverseTracking'] as Map)['status'] ?? 'in_progress'}',
                primaryColor,
              ),
            ),
          if (_shipmentsData['velocityDispatchStatus'] == 'CANCEL_REQUESTED')
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Cancellation requested from Velocity. If this order is in Velocity’s New queue without an AWB, cancel it in Velocity’s dashboard and click Cancel Order / Reconcile here.',
              ),
            ),
          if (_orderDetail.state.shipments.error != null)
            TextButton.icon(
              onPressed: _loadingDetail || _saving ? null : _loadDetail,
              icon: const Icon(Icons.refresh),
              label: const Text('Shipment data unavailable. Retry'),
            ),
          if (tracking['lastRawStatus'] != null)
            _buildPill('Latest Velocity status: ${tracking['lastRawStatus']}',
                primaryColor),
          if (operations.isEmpty && !_loadingShipments)
            const Text(
                'No shipment has been assigned by the dispatch team yet.'),
          for (final operation in operations)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                  '${operation['provider'] ?? 'Velocity'} · ${operation['bookingState'] ?? 'PENDING'}'),
              subtitle: Text([
                if (operation['carrier'] != null)
                  operation['carrier'].toString(),
                if (operation['awbCode'] != null) 'AWB ${operation['awbCode']}',
                if (operation['lastRawStatus'] != null)
                  operation['lastRawStatus'].toString(),
                if (operation['lastErrorMessage'] != null)
                  operation['lastErrorMessage'].toString(),
              ].join(' · ')),
            ),
          if (charges is List)
            for (final row in charges.whereType<Map>())
              _buildSummaryRow(
                'Carrier charges · AWB ${row['awbCode'] ?? '—'}',
                (row['charges'] ?? 'Unavailable').toString(),
                isDark,
              ),
        ],
      ),
    );
  }
}
