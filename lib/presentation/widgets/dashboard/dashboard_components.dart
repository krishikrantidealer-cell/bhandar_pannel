import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/dashboard_stats.dart';

String dashboardDate(DateTime? date) => date == null
    ? 'Unavailable'
    : DateFormat('dd MMM, hh:mm a').format(AppFormatters.indiaTime(date));
String dashboardLabel(String value) => value.isEmpty
    ? 'Unavailable'
    : value
        .toLowerCase()
        .split('_')
        .map((word) =>
            word.isEmpty ? '' : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
Color dashboardStatusColor(String status) => switch (status.toUpperCase()) {
      'DELIVERED' || 'CAPTURED' => const Color(0xFF10B981),
      'PROCESSING' ||
      'SHIPPED' ||
      'OUT_FOR_DELIVERY' ||
      'AUTHORIZED' =>
        const Color(0xFF3B82F6),
      'CANCELLED' => const Color(0xFFEF4444),
      'RTO' => const Color(0xFF8B5CF6),
      _ => const Color(0xFFF59E0B),
    };

class DashboardPanel extends StatelessWidget {
  final Widget child;
  const DashboardPanel({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
                color: isDark
                    ? const Color(0xFF222C27)
                    : Theme.of(context).dividerColor.withValues(alpha: .16)),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? .22 : .025),
                  blurRadius: 20,
                  offset: const Offset(0, 5))
            ]),
        child: Material(type: MaterialType.transparency, child: child));
  }
}

class DashboardColumns extends StatelessWidget {
  final bool wide;
  final Widget left, right;
  const DashboardColumns(
      {super.key, required this.wide, required this.left, required this.right});
  @override
  Widget build(BuildContext context) => wide
      ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 3, child: left),
          const SizedBox(width: 22),
          Expanded(flex: 2, child: right)
        ])
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [left, const SizedBox(height: 22), right]);
}

/// Compact, interactive KPI metric card for the dashboard summary strip.
class DashboardMetric extends StatefulWidget {
  final String label, value, detail;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool selected;
  const DashboardMetric(
      {super.key,
      required this.label,
      required this.value,
      required this.detail,
      required this.icon,
      required this.color,
      required this.onTap,
      this.selected = false});

  @override
  State<DashboardMetric> createState() => _DashboardMetricState();
}

class _DashboardMetricState extends State<DashboardMetric> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final accentForeground =
        isDark ? Color.lerp(widget.color, Colors.white, .32)! : widget.color;
    final borderRadius = BorderRadius.circular(14);
    final active = _isHovered || widget.selected;

    return Semantics(
      button: true,
      selected: widget.selected,
      label: '${widget.label}: ${widget.value}. ${widget.detail}',
      child: Tooltip(
        message: '${widget.label} · ${widget.detail}',
        waitDuration: const Duration(milliseconds: 450),
        child: MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          cursor: SystemMouseCursors.click,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              color: isDark ? const Color(0xFF141A17) : scheme.surface,
              border: Border.all(
                color: widget.selected
                    ? widget.color.withValues(alpha: .75)
                    : (isDark
                        ? const Color(0xFF222C27)
                        : theme.dividerColor.withValues(alpha: .22)),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: active ? (isDark ? .26 : .08) : .03),
                  blurRadius: active ? 14 : 8,
                  offset: Offset(0, active ? 4 : 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: borderRadius,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: widget.onTap,
                  borderRadius: borderRadius,
                  child: Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          height: active ? 3 : 2,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                widget.color.withValues(alpha: .9),
                                widget.color.withValues(alpha: .25),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: -6,
                        bottom: -8,
                        child: Transform.rotate(
                          angle: -0.2,
                          child: Icon(
                            widget.icon,
                            size: 44,
                            color: widget.color
                                .withValues(alpha: isDark ? .06 : .05),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(13, 12, 13, 11),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    widget.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: widget.color
                                        .withValues(alpha: isDark ? .18 : .11),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color:
                                          widget.color.withValues(alpha: .24),
                                    ),
                                  ),
                                  child: Icon(
                                    widget.icon,
                                    color: accentForeground,
                                    size: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                widget.value,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  height: 1.1,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.detail,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant
                                    .withValues(alpha: .82),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardBadge extends StatelessWidget {
  final String label;
  final Color color;
  const DashboardBadge({super.key, required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = dark ? Color.lerp(color, Colors.white, .55)! : color;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
            color: color.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: .25))),
        child: Text(label,
            style: TextStyle(
                color: foreground, fontSize: 11, fontWeight: FontWeight.w700)));
  }
}

class DashboardOrdersTable extends StatelessWidget {
  final List<DashboardOrder> orders;
  final bool narrow, attention;
  const DashboardOrdersTable(
      {super.key,
      required this.orders,
      required this.narrow,
      this.attention = false});
  void _open(BuildContext context, DashboardOrder order) =>
      context.push('/orders/${Uri.encodeComponent(order.orderId)}');
  Widget _payment(DashboardOrder order) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DashboardBadge(
                label: dashboardLabel(order.paymentStatus),
                color: dashboardStatusColor(order.paymentStatus)),
            const SizedBox(height: 4),
            Text(
                order.paymentType.isEmpty
                    ? 'Type unavailable'
                    : order.paymentType,
                style: const TextStyle(fontSize: 11))
          ]);
  @override
  Widget build(BuildContext context) {
    if (narrow) {
      return Column(
          children: orders
              .map((o) => InkWell(
                  onTap: () => _open(context, o),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                  child: Text(o.orderNumber,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700))),
                              const Icon(Icons.open_in_new, size: 16)
                            ]),
                            const SizedBox(height: 8),
                            Text(o.customerName.isEmpty
                                ? 'Customer name unavailable'
                                : o.customerName),
                            Text(o.customerPhone),
                            if (attention)
                              Text(dashboardLabel(o.attentionReason),
                                  style: const TextStyle(fontSize: 12)),
                            Text(
                                'Fulfillment: ${o.fulfillmentStatuses.isEmpty ? 'Not created' : o.fulfillmentStatuses.map(dashboardLabel).join(' / ')}',
                                style: const TextStyle(fontSize: 12)),
                            const SizedBox(height: 8),
                            Text(
                                '${dashboardDate(o.createdAt)} IST · ${AppFormatters.formatCurrency(o.totalAmount)}'),
                            const SizedBox(height: 10),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              _payment(o),
                              DashboardBadge(
                                  label: dashboardLabel(o.status),
                                  color: dashboardStatusColor(o.status))
                            ]),
                            const Divider(height: 20),
                          ]))))
              .toList());
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final headerStyle = TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: scheme.onSurfaceVariant);
    final borderColor = theme.dividerColor.withValues(alpha: .14);

    final colWidths = <int, TableColumnWidth>{
      0: const FlexColumnWidth(2.1),
      1: const FlexColumnWidth(2.1),
      2: const FlexColumnWidth(1.2),
      3: const FlexColumnWidth(1.4),
      4: const FlexColumnWidth(1.3),
      5: const FlexColumnWidth(1.4),
      if (attention) 6: const FlexColumnWidth(1.4),
      if (attention)
        7: const FixedColumnWidth(52)
      else
        6: const FixedColumnWidth(52),
    };

    final headers = [
      'ORDER / DATE (IST)',
      'CUSTOMER',
      'ORDER VALUE',
      'PAYMENT',
      'ORDER STATUS',
      'FULFILLMENT',
      if (attention) 'REASON',
      '',
    ];

    Widget cell(Widget child, {Alignment alignment = Alignment.centerLeft}) =>
        Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            child: Align(alignment: alignment, child: child));

    return LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    minWidth: c.maxWidth,
                    maxWidth: c.maxWidth < 760 ? 760 : c.maxWidth),
                child: Table(
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  columnWidths: colWidths,
                  children: [
                    TableRow(
                        decoration: BoxDecoration(
                            border:
                                Border(bottom: BorderSide(color: borderColor))),
                        children: headers
                            .map((h) => Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(10, 6, 10, 12),
                                child: Text(h,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: headerStyle)))
                            .toList()),
                    ...orders.map((o) => TableRow(
                            decoration: BoxDecoration(
                                border: Border(
                                    bottom: BorderSide(color: borderColor))),
                            children: [
                              TableRowInkWell(
                                  onTap: () => _open(context, o),
                                  child: cell(Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(o.orderNumber,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13)),
                                        const SizedBox(height: 3),
                                        Text(dashboardDate(o.createdAt),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: scheme.onSurfaceVariant))
                                      ]))),
                              TableRowInkWell(
                                  onTap: () => _open(context, o),
                                  child: cell(Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            o.customerName.isEmpty
                                                ? 'Name unavailable'
                                                : o.customerName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13)),
                                        const SizedBox(height: 3),
                                        Text(o.customerPhone,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 11.5,
                                                color: scheme.onSurfaceVariant))
                                      ]))),
                              TableRowInkWell(
                                  onTap: () => _open(context, o),
                                  child: cell(Text(
                                      AppFormatters.formatCurrency(
                                          o.totalAmount),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13)))),
                              TableRowInkWell(
                                  onTap: () => _open(context, o),
                                  child: cell(_payment(o))),
                              TableRowInkWell(
                                  onTap: () => _open(context, o),
                                  child: cell(DashboardBadge(
                                      label: dashboardLabel(o.status),
                                      color: dashboardStatusColor(o.status)))),
                              TableRowInkWell(
                                  onTap: () => _open(context, o),
                                  child: cell(Text(
                                      o.fulfillmentStatuses.isEmpty
                                          ? 'Not created'
                                          : o.fulfillmentStatuses
                                              .map(dashboardLabel)
                                              .join(' / '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          fontSize: 12.5,
                                          color: scheme.onSurfaceVariant)))),
                              if (attention)
                                TableRowInkWell(
                                    onTap: () => _open(context, o),
                                    child: cell(Text(
                                        dashboardLabel(o.attentionReason),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: scheme.onSurfaceVariant)))),
                              cell(
                                  IconButton(
                                      tooltip: 'Open ${o.orderNumber}',
                                      onPressed: () => _open(context, o),
                                      icon: const Icon(Icons.arrow_forward,
                                          size: 18)),
                                  alignment: Alignment.centerRight),
                            ])),
                  ],
                ))));
  }
}

class DashboardTopProductsTable extends StatelessWidget {
  final List<DashboardTopProduct> products;
  const DashboardTopProductsTable({super.key, required this.products});

  void _open(BuildContext context, DashboardTopProduct product) =>
      context.push('/products/${Uri.encodeComponent(product.productId)}');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = theme.dividerColor.withValues(alpha: .14);
    final headerStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
      color: scheme.onSurfaceVariant,
    );

    return LayoutBuilder(builder: (context, c) {
      if (c.maxWidth < 720) {
        return Column(
          children: products.asMap().entries.map((entry) {
            final rank = entry.key + 1;
            final p = entry.value;
            return InkWell(
              onTap: () => _open(context, p),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: borderColor)),
                ),
                child: Row(
                  children: [
                    _ProductThumb(imageUrl: p.imageUrl, rank: rank),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${p.units} sold · ${AppFormatters.formatCurrency(p.merchandiseValue)}'
                            '${p.categoryName.isNotEmpty ? ' · ${p.categoryName}' : ''}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward, size: 17),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      }

      const colWidths = <int, TableColumnWidth>{
        0: FixedColumnWidth(56),
        1: FlexColumnWidth(2.8),
        2: FlexColumnWidth(1.4),
        3: FlexColumnWidth(1.2),
        4: FlexColumnWidth(1.5),
        5: FlexColumnWidth(1.4),
        6: FlexColumnWidth(1.3),
      };

      Widget cell(Widget child) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            child: Align(alignment: Alignment.centerLeft, child: child),
          );

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: c.maxWidth,
            maxWidth: c.maxWidth < 920 ? 920 : c.maxWidth,
          ),
          child: Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            columnWidths: colWidths,
            children: [
              TableRow(
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: borderColor)),
                ),
                children: const [
                  'IMAGE',
                  'PRODUCT-TITLE',
                  'CATEGORY',
                  'PRICE',
                  'VARIANTS',
                  'BRAND',
                  'AVAILABILITY',
                ]
                    .map((h) => Padding(
                          padding: const EdgeInsets.fromLTRB(10, 6, 10, 12),
                          child: Text(
                            h,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: headerStyle,
                          ),
                        ))
                    .toList(),
              ),
              ...products.asMap().entries.map((entry) {
                final rank = entry.key + 1;
                final p = entry.value;
                final inStock = p.availableStock > 0;
                return TableRow(
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: borderColor)),
                  ),
                  children: [
                    TableRowInkWell(
                      onTap: () => _open(context, p),
                      child:
                          cell(_ProductThumb(imageUrl: p.imageUrl, rank: rank)),
                    ),
                    TableRowInkWell(
                      onTap: () => _open(context, p),
                      child: cell(Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '#$rank · ${p.units} units · ${AppFormatters.formatCurrency(p.merchandiseValue)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      )),
                    ),
                    TableRowInkWell(
                      onTap: () => _open(context, p),
                      child: cell(p.categoryName.isEmpty
                          ? Text('—',
                              style: TextStyle(color: scheme.onSurfaceVariant))
                          : DashboardBadge(
                              label: p.categoryName,
                              color: const Color(0xFF16834B),
                            )),
                    ),
                    TableRowInkWell(
                      onTap: () => _open(context, p),
                      child: cell(p.price > 0
                          ? FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  AppFormatters.formatCurrency(p.price),
                                  style: const TextStyle(
                                    color: Color(0xFF22C55E),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                if (p.mrp > p.price) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    AppFormatters.formatCurrency(p.mrp),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      decoration: TextDecoration.lineThrough,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ))
                          : Text(
                              AppFormatters.formatCurrency(p.merchandiseValue),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            )),
                    ),
                    TableRowInkWell(
                      onTap: () => _open(context, p),
                      child: cell(p.variantCount > 0
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: scheme.onSurface
                                        .withValues(alpha: isDark ? .08 : .06),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${p.variantCount} Variants',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (p.variantSummary.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    p.variantSummary,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            )
                          : Text('—',
                              style:
                                  TextStyle(color: scheme.onSurfaceVariant))),
                    ),
                    TableRowInkWell(
                      onTap: () => _open(context, p),
                      child: cell(Text(
                        p.brandName.isEmpty ? '—' : p.brandName.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      )),
                    ),
                    TableRowInkWell(
                      onTap: () => _open(context, p),
                      child: cell(DashboardBadge(
                        label: inStock
                            ? 'In stock · ${p.availableStock}'
                            : 'Out of stock',
                        color: inStock
                            ? const Color(0xFF16834B)
                            : const Color(0xFFB63434),
                      )),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      );
    });
  }
}

class _ProductThumb extends StatelessWidget {
  final String imageUrl;
  final int rank;
  const _ProductThumb({required this.imageUrl, required this.rank});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (imageUrl.isEmpty) {
      return CircleAvatar(
        radius: 18,
        backgroundColor: scheme.primary.withValues(alpha: .14),
        child: Text(
          '$rank',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: scheme.primary,
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        width: 38,
        height: 38,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              '$rank',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
