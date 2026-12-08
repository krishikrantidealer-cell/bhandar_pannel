import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/utils/formatters.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/dashboard/dashboard_bloc.dart';
import '../../logic/dashboard/dashboard_event.dart';
import '../../logic/dashboard/dashboard_state.dart';
import '../../models/dashboard_stats.dart';
import '../widgets/dashboard/dashboard_components.dart';
import '../widgets/dashboard/dashboard_charts.dart';
import '../widgets/image_preview.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});
  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  final _search = TextEditingController();
  final _operationsKey = GlobalKey();
  final _analyticsKey = GlobalKey();
  Timer? _debounce;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<DashboardBloc>();
    final filters = bloc.state.filters;
    _search.text = filters['search'] ?? '';
    if (filters.containsKey('stock')) {
      _tab = 2;
    } else if (filters.containsKey('attention')) {
      _tab = 1;
    }
    if (bloc.state.status == DashboardStatus.failure ||
        (bloc.state.status == DashboardStatus.initial &&
            !bloc.state.isLoading)) {
      bloc.add(const LoadDashboardData());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _load(Map<String, String?> changes, {bool resetPage = true}) {
    final filters =
        Map<String, String>.from(context.read<DashboardBloc>().state.filters);
    for (final entry in changes.entries) {
      if (entry.value == null || entry.value!.isEmpty) {
        filters.remove(entry.key);
      } else {
        filters[entry.key] = entry.value!;
      }
    }
    if (resetPage) filters.remove('page');
    context.read<DashboardBloc>().add(LoadDashboardData(filters: filters));
  }

  void _showOperations(int tab, {String? reason, bool out = false}) {
    _debounce?.cancel();
    _search.clear();
    setState(() => _tab = tab);
    _load({
      'search': null,
      'status': null,
      'attention': reason,
      'stock': out ? 'out' : null
    });
    final target = _operationsKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(target,
          duration: const Duration(milliseconds: 300));
    }
  }

  Future<void> _period(String? value) async {
    if (value == null) return;
    if (value != 'custom') {
      _load({'period': value, 'from': null, 'to': null});
      return;
    }
    final fromCurrent =
        DateTime.tryParse(context.read<DashboardBloc>().state.stats.periodFrom);
    final toCurrent =
        DateTime.tryParse(context.read<DashboardBloc>().state.stats.periodTo);
    final range = await showDashboardDateRangeDialog(
      context,
      initialRange: (fromCurrent != null && toCurrent != null)
          ? DateTimeRange(start: fromCurrent, end: toCurrent)
          : null,
    );
    if (!mounted || range == null) return;
    _load({
      'period': 'custom',
      'from': DateFormat('yyyy-MM-dd').format(range.start),
      'to': DateFormat('yyyy-MM-dd').format(range.end)
    });
  }

  void _selectMonth(int month) {
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    if (month < 1 || month > now.month) return;
    final from = DateTime.utc(now.year, month, 1);
    final monthEnd = DateTime.utc(now.year, month + 1, 0);
    final todayIst = DateTime.utc(now.year, now.month, now.day);
    final to = monthEnd.isAfter(todayIst) ? todayIst : monthEnd;
    _load({
      'period': 'custom',
      'from': DateFormat('yyyy-MM-dd').format(from),
      'to': DateFormat('yyyy-MM-dd').format(to),
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = context
        .select((AuthBloc bloc) => bloc.state.currentUser?.name.trim() ?? '');
    return BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
      final stats = state.stats;
      final hasData = stats.generatedAt != null;
      return LayoutBuilder(builder: (context, constraints) {
        final narrow = constraints.maxWidth < 650;
        return SingleChildScrollView(
            padding: EdgeInsets.all(narrow ? 16 : 28),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(state, narrow, name),
                  if (state.isLoading)
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: LinearProgressIndicator(minHeight: 3)),
                  if (state.isLoading && hasData)
                    const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                            'Updating filters... Showing the previous snapshot until loading completes.',
                            style: TextStyle(fontSize: 12))),
                  if (state.status == DashboardStatus.failure)
                    Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: DashboardPanel(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(
                                  hasData
                                      ? 'Could not refresh. The previous snapshot is shown below.'
                                      : 'Dashboard could not be loaded.',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text(state.errorMessage ?? 'Please try again.'),
                              TextButton.icon(
                                  onPressed: () => _load({}, resetPage: false),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Retry')),
                            ]))),
                  if (!hasData && state.status != DashboardStatus.failure)
                    const Padding(
                        padding: EdgeInsets.all(64),
                        child: Center(child: CircularProgressIndicator())),
                  if (hasData) ...[
                    const SizedBox(height: 16),
                    _metrics(stats, constraints.maxWidth),
                    const SizedBox(height: 18),
                    Container(
                        key: _operationsKey, child: _operations(state, narrow)),
                    const SizedBox(height: 22),
                    Container(
                        key: _analyticsKey,
                        child: DashboardTrendChart(
                          stats: stats,
                          filters: state.filters,
                          onPeriodChanged: _period,
                          onMonthSelected: _selectMonth,
                          onCustomRange: () => _period('custom'),
                        )),
                    const SizedBox(height: 22),
                    _topProducts(stats),
                    const SizedBox(height: 22),
                    _commerceHealth(stats, constraints.maxWidth > 950),
                  ],
                ]));
      });
    });
  }

  String _formatPeriodRange(String fromRaw, String toRaw) {
    final from = DateTime.tryParse(fromRaw);
    final to = DateTime.tryParse(toRaw);
    if (from == null || to == null) return '$fromRaw – $toRaw';
    if (from.year == to.year) {
      return '${DateFormat('MMM d').format(from)} – ${DateFormat('MMM d, yyyy').format(to)}';
    }
    return '${DateFormat('MMM d, yyyy').format(from)} – ${DateFormat('MMM d, yyyy').format(to)}';
  }

  Widget _header(DashboardState state, bool narrow, String name) {
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final updatedIst = state.stats.generatedAt
        ?.toUtc()
        .add(const Duration(hours: 5, minutes: 30));
    final title =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$greeting, ${name.isEmpty ? 'Admin' : name}',
          style: TextStyle(
              color: Colors.white,
              fontSize: narrow ? 24 : 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5)),
      const SizedBox(height: 6),
      const Text("Here's what's happening with your store today.",
          style: TextStyle(color: Color(0xFFE0F0E7), fontSize: 13.5)),
      const SizedBox(height: 18),
      Text(
          updatedIst == null
              ? 'Loading store overview'
              : 'Last updated: ${DateFormat('h:mm a').format(updatedIst)}',
          style: const TextStyle(color: Color(0xFFD0EBDD), fontSize: 12)),
    ]);
    final controls = Column(
        crossAxisAlignment:
            narrow ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Text(DateFormat('EEEE, d MMMM yyyy').format(now),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                    height: 42,
                    width: 186,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 15, color: Color(0xFF183D2B)),
                      const SizedBox(width: 8),
                      Expanded(
                          child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                  isExpanded: true,
                                  key: const ValueKey('dashboard-period'),
                                  value: state.filters['period'] ?? '7d',
                                  dropdownColor: Colors.white,
                                  icon: const Icon(Icons.keyboard_arrow_down,
                                      size: 18, color: Color(0xFF183D2B)),
                                  style: const TextStyle(
                                      color: Color(0xFF183D2B),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'today',
                                        child: Text('Today',
                                            overflow: TextOverflow.ellipsis)),
                                    DropdownMenuItem(
                                        value: '7d',
                                        child: Text('Last 7 days',
                                            overflow: TextOverflow.ellipsis)),
                                    DropdownMenuItem(
                                        value: '30d',
                                        child: Text('Last 30 days',
                                            overflow: TextOverflow.ellipsis)),
                                    DropdownMenuItem(
                                        value: 'custom',
                                        child: Text('Custom range',
                                            overflow: TextOverflow.ellipsis))
                                  ],
                                  onChanged: _period))),
                    ])),
                SizedBox(
                    width: 42,
                    height: 42,
                    child: IconButton(
                        tooltip: 'Refresh dashboard',
                        onPressed: state.isLoading
                            ? null
                            : () => _load({}, resetPage: false),
                        style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFF5A623),
                            disabledBackgroundColor:
                                const Color(0xFFF5A623).withValues(alpha: .55),
                            foregroundColor: const Color(0xFF183D2B),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10))),
                        icon: const Icon(Icons.refresh_rounded, size: 20))),
                if (state.filters['period'] == 'custom')
                  SizedBox(
                      width: 42,
                      height: 42,
                      child: IconButton.filledTonal(
                          tooltip: 'Change custom dates',
                          onPressed: () => _period('custom'),
                          style: IconButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10))),
                          icon: const Icon(Icons.edit_calendar, size: 19))),
              ]),
          if (state.stats.periodFrom.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                    _formatPeriodRange(
                        state.stats.periodFrom, state.stats.periodTo),
                    style: const TextStyle(
                        color: Color(0xFFD0EBDD), fontSize: 12))),
        ]);
    return Container(
        padding: EdgeInsets.symmetric(
            horizontal: narrow ? 20 : 26, vertical: narrow ? 18 : 22),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
                colors: [Color(0xFF103A28), Color(0xFF23864D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight)),
        child: narrow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [title, const SizedBox(height: 24), controls])
            : Row(children: [
                Expanded(child: title),
                const SizedBox(width: 20),
                controls
              ]));
  }

  Widget _metrics(DashboardStats s, double width) {
    final columns = width >= 960
        ? 6
        : width >= 600
            ? 3
            : width >= 380
                ? 2
                : 1;
    final cards = [
      DashboardMetric(
          label: 'Net online revenue',
          value: AppFormatters.formatCompactCurrency(s.totalNetOnlineRevenue),
          detail: 'Selected period · excludes COD',
          icon: Icons.currency_rupee,
          color: const Color(0xFF10B981),
          onTap: () {
            final target = _analyticsKey.currentContext;
            if (target != null) {
              Scrollable.ensureVisible(target,
                  duration: const Duration(milliseconds: 300));
            }
          }),
      DashboardMetric(
          label: 'Orders',
          value: AppFormatters.formatNumber(s.totalOrders),
          detail: 'Placed in selected period',
          icon: Icons.shopping_bag_outlined,
          color: const Color(0xFF10B981),
          selected: _tab == 0,
          onTap: () => _showOperations(0)),
      DashboardMetric(
          label: 'Customers',
          value: AppFormatters.formatNumber(s.totalCustomers),
          detail:
              '${AppFormatters.formatNumber(s.newCustomers)} joined in selected period',
          icon: Icons.people_outline,
          color: const Color(0xFF10B981),
          onTap: () => context.go('/customers')),
      DashboardMetric(
          label: 'Needs attention',
          value: AppFormatters.formatNumber(s.attentionOrderCount),
          detail: 'Current backlog · all dates',
          icon: Icons.flag_outlined,
          color: const Color(0xFFF59E0B),
          selected: _tab == 1,
          onTap: () => _showOperations(1)),
      DashboardMetric(
          label: 'Active products',
          value: AppFormatters.formatNumber(s.totalProducts),
          detail:
              'Current · ${AppFormatters.formatNumber(s.activeCategories)} active categories',
          icon: Icons.inventory_2_outlined,
          color: const Color(0xFF10B981),
          onTap: () => context.go('/products')),
      DashboardMetric(
          label: 'Low stock',
          value: AppFormatters.formatNumber(s.lowStockVariantCount),
          detail:
              'Below 10 units · includes ${AppFormatters.formatNumber(s.outOfStockVariantCount)} empty',
          icon: Icons.warning_amber_rounded,
          color: const Color(0xFFEF4444),
          selected: _tab == 2,
          onTap: () => _showOperations(2)),
    ];

    const spacing = 10.0;
    final rows = <Widget>[];
    for (var i = 0; i < cards.length; i += columns) {
      final rowCards = cards.skip(i).take(columns).toList();
      final rowChildren = <Widget>[];
      for (var j = 0; j < columns; j++) {
        if (j > 0) rowChildren.add(const SizedBox(width: spacing));
        rowChildren.add(
          Expanded(
            child: j < rowCards.length ? rowCards[j] : const SizedBox.shrink(),
          ),
        );
      }
      if (rows.isNotEmpty) rows.add(const SizedBox(height: spacing));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rowChildren,
        ),
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _operations(DashboardState state, bool narrow) {
    final s = state.stats;
    final orders =
        (_tab == 0 ? s.recentOrders : s.attentionRows).take(10).toList();
    final lowStock = s.lowStockVariants.take(10).toList();
    return DashboardPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 4,
                children: [
              const Text('Operations overview',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              DashboardBadge(
                  label: const [
                    'Recent orders',
                    'Needs attention',
                    'Low stock'
                  ][_tab],
                  color: const [
                    Color(0xFF3B82F6),
                    Color(0xFFF59E0B),
                    Color(0xFFEF4444)
                  ][_tab]),
            ])),
        TextButton(
            onPressed: () => context.go(_tab == 2 ? '/products' : '/orders'),
            child: const Text('View all →'))
      ]),
      const SizedBox(height: 14),
      _operationsToolbar(state, narrow),
      const SizedBox(height: 14),
      if (_tab != 0) ...[
        Text(
            _tab == 1
                ? 'Current backlog across all dates. Oldest updated orders first.'
                : 'Current active variants with fewer than 10 units.',
            style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 14),
      ],
      if (state.isLoading) const LinearProgressIndicator(minHeight: 2),
      if ((_tab == 2 ? lowStock.isEmpty : orders.isEmpty))
        const Padding(
            padding: EdgeInsets.all(36),
            child: Center(child: Text('No records match these filters.')))
      else if (_tab == 2)
        ...lowStock.map((v) => ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            leading: ImagePreview(
              url: v.imageUrl.isNotEmpty ? v.imageUrl : null,
              width: 42,
              height: 42,
              borderRadius: 8,
              enableEnlarge: false,
              title: v.title,
            ),
            title: Text(
              v.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
            subtitle: Text(
              '${v.variantLabel} · ${v.sku}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            trailing: DashboardBadge(
                label: v.stock <= 0
                    ? 'Out of stock'
                    : '${AppFormatters.formatNumber(v.stock)} left',
                color: v.stock <= 0
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFF59E0B)),
            onTap: () =>
                context.push('/products/${Uri.encodeComponent(v.productId)}')))
      else
        DashboardOrdersTable(
            orders: orders, narrow: narrow, attention: _tab == 1),
    ]));
  }

  Widget _operationsToolbar(DashboardState state, bool narrow) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: .22)),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: scheme.primary, width: 1.4),
    );
    InputDecoration fieldDecoration({
      required String hint,
      required IconData icon,
      Widget? suffixIcon,
    }) =>
        InputDecoration(
          counterText: '',
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 13,
            color: scheme.onSurfaceVariant.withValues(alpha: .8),
          ),
          filled: true,
          fillColor: scheme.surface,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          prefixIcon: Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 40, minHeight: 40),
          suffixIcon: suffixIcon,
          border: border,
          enabledBorder: border,
          focusedBorder: focusedBorder,
        );

    final searchField = SizedBox(
      width: narrow ? double.infinity : 320,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _search,
        builder: (context, value, _) => TextField(
          controller: _search,
          maxLength: 100,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          decoration: fieldDecoration(
            hint: _tab == 2
                ? 'Search product or SKU...'
                : 'Search order, name or phone...',
            icon: Icons.search_rounded,
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _debounce?.cancel();
                      _search.clear();
                      _load({'search': null});
                    },
                    icon: const Icon(Icons.close_rounded, size: 17),
                  ),
          ),
          onChanged: (text) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 350),
                () => _load({'search': text.trim()}));
          },
        ),
      ),
    );

    final statusDropdown = SizedBox(
      width: narrow ? double.infinity : 200,
      child: DropdownButtonFormField<String>(
        key: ValueKey('status-${state.filters['status']}'),
        initialValue: state.filters['status'] ?? '',
        isExpanded: true,
        icon: Icon(Icons.keyboard_arrow_down_rounded,
            size: 18, color: scheme.onSurfaceVariant),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        decoration: fieldDecoration(
          hint: 'All statuses',
          icon: Icons.filter_list_rounded,
        ),
        items: const [
          '',
          'PENDING',
          'CONFIRMED',
          'SHIPPED',
          'DELIVERED',
          'HOLD',
          'CANCELLED',
          'REFUNDED',
          'FAILED',
        ]
            .map((v) => DropdownMenuItem(
                  value: v,
                  child: Text(
                    v.isEmpty ? 'All statuses' : dashboardLabel(v),
                    overflow: TextOverflow.ellipsis,
                  ),
                ))
            .toList(),
        onChanged: (v) => _load({'status': v}),
      ),
    );

    final reasonDropdown = SizedBox(
      width: narrow ? double.infinity : 210,
      child: DropdownButtonFormField<String>(
        key: ValueKey('reason-${state.filters['attention']}'),
        initialValue: state.filters['attention'] ?? '',
        isExpanded: true,
        icon: Icon(Icons.keyboard_arrow_down_rounded,
            size: 18, color: scheme.onSurfaceVariant),
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
        decoration: fieldDecoration(
          hint: 'All reasons',
          icon: Icons.flag_outlined,
        ),
        items: const ['', 'PENDING_FULFILLMENT', 'HOLD', 'RETURN_REQUESTED']
            .map((v) => DropdownMenuItem(
                  value: v,
                  child: Text(
                    v.isEmpty ? 'All reasons' : dashboardLabel(v),
                    overflow: TextOverflow.ellipsis,
                  ),
                ))
            .toList(),
        onChanged: (v) => _load({'attention': v}),
      ),
    );

    final hasFilters = _search.text.trim().isNotEmpty ||
        (state.filters['status']?.isNotEmpty ?? false) ||
        (state.filters['attention']?.isNotEmpty ?? false) ||
        state.filters['stock'] == 'out';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: isDark ? .03 : .025),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .14)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          searchField,
          if (_tab != 2) statusDropdown,
          if (_tab == 1) reasonDropdown,
          if (_tab == 2)
            FilterChip(
              label: const Text('Out of stock only'),
              selected: state.filters['stock'] == 'out',
              onSelected: (v) => _load({'stock': v ? 'out' : null}),
            ),
          if (hasFilters)
            TextButton.icon(
              onPressed: () {
                _debounce?.cancel();
                _search.clear();
                _load({
                  'search': null,
                  'status': null,
                  'attention': null,
                  'stock': null,
                });
              },
              icon: const Icon(Icons.restart_alt_rounded, size: 16),
              label: const Text('Reset'),
            ),
        ],
      ),
    );
  }

  Widget _topProducts(DashboardStats s) {
    final top5 = s.topProducts.take(5).toList();
    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Top-selling products',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Top 5 most ordered products',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context.go('/products'),
                child: const Text('View all →'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (top5.isEmpty)
            const Padding(
              padding: EdgeInsets.all(28),
              child: Center(
                child: Text('No eligible product sales in this period.'),
              ),
            )
          else
            DashboardTopProductsTable(products: top5),
        ],
      ),
    );
  }

  Widget _commerceHealth(DashboardStats s, bool wide) => DashboardColumns(
        wide: wide,
        left: DashboardPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Payments & COD overview',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Online amounts use orders placed in this period. Unsettled refunds are current; completed transfers use transfer date.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 14),
              _moneyRow('Online captured', s.payments.onlineCaptured),
              _moneyRow('Gateway refunds observed', s.payments.onlineRefunded),
              _moneyRow(
                  'Net online after gateway refunds', s.totalNetOnlineRevenue),
              const Divider(height: 20),
              _moneyRow('COD due at order placement', s.payments.codDue),
              _moneyRow('Recorded COD collected', s.payments.codCollected),
              _moneyRow(
                'Unsettled manual refunds (${s.pendingManualRefundCount})',
                s.payments.pendingManualRefunds,
              ),
              _moneyRow('Manual transfers completed in period',
                  s.payments.completedManualRefunds),
              const Divider(height: 20),
              _moneyRow(
                'Average net / retained-payment order',
                s.averageNetOnlineRevenuePerPaidOrder,
              ),
            ],
          ),
        ),
        right: DashboardPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Operations, content & readiness',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Current store queues, published content and service readiness.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar:
                        const Icon(Icons.assignment_late_outlined, size: 16),
                    label: Text('Offline cases: ${s.openOfflineCaseCount}'),
                    onPressed: () => context.go('/orders'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.local_shipping_outlined, size: 16),
                    label: Text('Shipment issues: ${s.shipmentIssueCount}'),
                    onPressed: () => context.go('/orders'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.rate_review_outlined, size: 16),
                    label: Text('Pending reviews: ${s.pendingReviews}'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.inventory_outlined, size: 16),
                    label: Text('Inactive products: ${s.inactiveProducts}'),
                    onPressed: () => context.go('/products'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.person_off_outlined, size: 16),
                    label: Text('Restricted customers: ${s.blockedCustomers}'),
                    onPressed: () => context.go('/customers'),
                  ),
                ],
              ),
              const Divider(height: 22),
              Text(
                'Coupons: ${s.activeCoupons} active · ${s.scheduledCoupons} scheduled · ${s.expiredCoupons} expired',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text(
                'Content: ${s.activeBanners} active banners · ${s.publishedBlogs} published / ${s.draftBlogs} draft blogs',
                style: const TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 6),
              Text(
                'Storefront: ${s.hasPublishedStorefront ? 'Published' : 'Unpublished'}${s.hasDraftStorefront ? ' · Draft ready' : ''}',
                style: const TextStyle(fontSize: 12.5),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => context.go('/coupons'),
                    child: const Text('Coupons →'),
                  ),
                  TextButton(
                    onPressed: () => context.go('/banners'),
                    child: const Text('Banners →'),
                  ),
                  TextButton(
                    onPressed: () => context.go('/support-policies'),
                    child: const Text('Support & Policies →'),
                  ),
                ],
              ),
              const Divider(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _readinessBadge('MongoDB connection', s.readiness.mongodb,
                      activeLabel: 'Connected', inactiveLabel: 'Unavailable'),
                  _readinessBadge('Redis connection', s.readiness.redis,
                      activeLabel: 'Connected', inactiveLabel: 'Unavailable'),
                  _readinessBadge('Catalog GCS', s.readiness.gcsConfigured,
                      activeLabel: 'Configured',
                      inactiveLabel: 'Not configured'),
                  _readinessBadge('Review GCS', s.readiness.reviewGcsConfigured,
                      activeLabel: 'Configured',
                      inactiveLabel: 'Not configured'),
                  _readinessBadge('Razorpay', s.readiness.razorpayConfigured,
                      activeLabel: 'Configured',
                      inactiveLabel: 'Not configured'),
                  _readinessBadge('Shipping operations',
                      s.readiness.shippingOperationsConfigured,
                      activeLabel: 'Configured',
                      inactiveLabel: 'Not configured'),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _moneyRow(String label, double amount) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
            const SizedBox(width: 12),
            Text(
              AppFormatters.formatCurrency(amount),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ],
        ),
      );

  Widget _readinessBadge(String label, bool ok,
          {required String activeLabel, required String inactiveLabel}) =>
      DashboardBadge(
        label: '$label: ${ok ? activeLabel : inactiveLabel}',
        color: ok ? const Color(0xFF16834B) : const Color(0xFFB63434),
      );
}
