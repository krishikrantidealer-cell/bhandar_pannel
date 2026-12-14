import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/routing/route_paths.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/customers/customer_directory_cubit.dart';
import '../../logic/customers/customer_detail_cubit.dart';
import '../../logic/theme/theme_state.dart';
import '../widgets/dashboard/dashboard_components.dart';

String _text(Object? value) => value?.toString().trim() ?? '';

String _join(Iterable<Object?> values, String separator) =>
    values.map(_text).where((value) => value.isNotEmpty).join(separator);

String _customerName(Map row) {
  final name = _join([row['firstName'], row['lastName']], ' ');
  return name.isEmpty ? 'Unnamed Customer' : name;
}

Color _accountStatusColor(String status) {
  switch (status.toUpperCase()) {
    case 'ACTIVE':
      return const Color(0xFF10B981);
    case 'BLOCKED':
    case 'SUSPENDED':
      return const Color(0xFFF59E0B);
    default:
      return const Color(0xFF94A3B8);
  }
}

Color _orderStatusColor(String status) {
  switch (status.toUpperCase()) {
    case 'CONFIRMED':
      return const Color(0xFF3B82F6);
    case 'SHIPPED':
      return const Color(0xFF8B5CF6);
    case 'DELIVERED':
      return const Color(0xFF10B981);
    case 'CANCELLED':
    case 'FAILED':
      return const Color(0xFFEF4444);
    case 'HOLD':
    case 'REFUNDED':
      return const Color(0xFFF59E0B);
    default:
      return const Color(0xFF94A3B8);
  }
}

Widget _statusPill(String label, Color color, {IconData? icon}) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withValues(alpha: 0.35)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

void _copyText(BuildContext context, String value, String label) {
  Clipboard.setData(ClipboardData(text: value));
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('$label copied to clipboard'),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class CustomersView extends StatelessWidget {
  const CustomersView({super.key, this.refreshSignals});

  final Stream<String>? refreshSignals;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (context) => CustomerDirectoryCubit(
            context.read<BhandarRepository>(),
            refreshSignals: refreshSignals)
          ..load(1),
        child: const _CustomerDirectory(),
      );
}

class _CustomerDirectory extends StatefulWidget {
  const _CustomerDirectory();

  @override
  State<_CustomerDirectory> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<_CustomerDirectory> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  int _limit = 25;
  String _search = '';
  String? _accountStatus;
  bool? _isPhoneVerified;

  CustomerDirectoryCubit get _directory =>
      context.read<CustomerDirectoryCubit>();
  int get _page => _directory.state.page;
  int get _pages => _directory.state.pages;
  int get _total => _directory.state.total;
  bool get _loading => _directory.state.loading;
  String? get _error => _directory.state.errorMessage;
  List<Map<String, dynamic>> get _rows => _directory.state.rows;
  Map<String, dynamic> get _summary => _directory.state.summary;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load(int page) {
    _debounce?.cancel();
    return _directory.load(page,
        search: _search,
        limit: _limit == 25 ? null : _limit,
        accountStatus: _accountStatus,
        isPhoneVerified: _isPhoneVerified);
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _search = '';
      _accountStatus = null;
      _isPhoneVerified = null;
      _limit = 25;
    });
    _load(1);
  }

  int _summaryInt(String key, [int fallback = 0]) {
    final raw = _summary[key];
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '') ?? fallback;
  }

  @override
  Widget build(BuildContext context) {
    context.watch<CustomerDirectoryCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final cardColor = isDark ? const Color(0xFF141A17) : Colors.white;
    final wellColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);

    final themeState = context.watch<ThemeBloc?>()?.state ?? const ThemeState();
    final totalCustomers = _summaryInt('totalCustomers', _total);
    final activeCount = _summaryInt('activeCount');
    final blockedCount = _summaryInt('blockedCount');
    final suspendedCount = _summaryInt('suspendedCount');
    final verifiedPhoneCount = _summaryInt('verifiedPhoneCount');

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final isCompact = maxW < 760;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  gradient: isDark
                      ? const LinearGradient(
                          colors: [Color(0xFF111C17), Color(0xFF141A17)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : const LinearGradient(
                          colors: [Color(0xFFECFDF5), Color(0xFFFFFFFF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                  borderRadius: BorderRadius.circular(themeState.borderRadius),
                  border: Border.all(color: borderColor),
                ),
                child: isCompact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: const Color(0xFF10B981)
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.people_alt_rounded,
                                  size: 20,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 6,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          'Customer Directory',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: isDark
                                                ? const Color(0xFFF8FAFC)
                                                : const Color(0xFF0F172A),
                                          ),
                                        ),
                                        _statusPill(
                                          '${AppFormatters.formatNumber(totalCustomers)} Users',
                                          const Color(0xFF10B981),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Account moderation · Verification status · Saved addresses & order history',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _loading ? null : () => _load(_page),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 15),
                            label: const Text(
                              'Refresh',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: const Color(0xFF10B981)
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.people_alt_rounded,
                                    size: 20,
                                    color: Color(0xFF10B981),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 10,
                                        runSpacing: 6,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            'Customer Directory',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: isDark
                                                  ? const Color(0xFFF8FAFC)
                                                  : const Color(0xFF0F172A),
                                            ),
                                          ),
                                          _statusPill(
                                            '${AppFormatters.formatNumber(totalCustomers)} Users',
                                            const Color(0xFF10B981),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Account moderation · Verification status · Saved addresses & order history',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: isDark
                                              ? const Color(0xFF94A3B8)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _loading ? null : () => _load(_page),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            icon: const Icon(Icons.refresh_rounded, size: 15),
                            label: const Text(
                              'Refresh',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),

              const SizedBox(height: 16),

              // Clickable KPI Strip
              _buildKpiStrip(
                maxWidth: maxW,
                themeState: themeState,
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                totalCustomers: totalCustomers,
                activeCount: activeCount,
                blockedCount: blockedCount,
                suspendedCount: suspendedCount,
                verifiedPhoneCount: verifiedPhoneCount,
              ),

              const SizedBox(height: 16),

              // Search & Filters Bar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(themeState.borderRadius),
                  border: Border.all(color: borderColor),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: isCompact ? maxW - 68 : 340,
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(fontSize: 13),
                        onChanged: (value) {
                          _debounce?.cancel();
                          _debounce = Timer(
                            const Duration(milliseconds: 320),
                            () {
                              if (!mounted) return;
                              _search = value;
                              _load(1);
                            },
                          );
                        },
                        decoration: InputDecoration(
                          hintText: 'Search name, phone, email, or ID...',
                          hintStyle: TextStyle(
                            fontSize: 12.5,
                            color: isDark
                                ? const Color(0xFF64748B)
                                : const Color(0xFF94A3B8),
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            size: 18,
                          ),
                          filled: true,
                          fillColor: wellColor,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: borderColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _buildDropdownFilter<String?>(
                      value: _accountStatus,
                      wellColor: wellColor,
                      borderColor: borderColor,
                      isDark: isDark,
                      items: const [
                        DropdownMenuItem(
                          value: null,
                          child: Text('All Statuses'),
                        ),
                        DropdownMenuItem(
                          value: 'ACTIVE',
                          child: Text('Active'),
                        ),
                        DropdownMenuItem(
                          value: 'BLOCKED',
                          child: Text('Blocked'),
                        ),
                        DropdownMenuItem(
                          value: 'SUSPENDED',
                          child: Text('Suspended'),
                        ),
                      ],
                      onChanged: (val) {
                        setState(() => _accountStatus = val);
                        _load(1);
                      },
                    ),
                    _buildDropdownFilter<bool?>(
                      value: _isPhoneVerified,
                      wellColor: wellColor,
                      borderColor: borderColor,
                      isDark: isDark,
                      items: const [
                        DropdownMenuItem(
                          value: null,
                          child: Text('All Verification'),
                        ),
                        DropdownMenuItem(
                          value: true,
                          child: Text('Phone Verified'),
                        ),
                        DropdownMenuItem(
                          value: false,
                          child: Text('Unverified'),
                        ),
                      ],
                      onChanged: (val) {
                        setState(() => _isPhoneVerified = val);
                        _load(1);
                      },
                    ),
                    _buildDropdownFilter<int>(
                      value: _limit,
                      wellColor: wellColor,
                      borderColor: borderColor,
                      isDark: isDark,
                      items: const [
                        DropdownMenuItem(
                          value: 20,
                          child: Text('20 / page'),
                        ),
                        DropdownMenuItem(
                          value: 25,
                          child: Text('25 / page'),
                        ),
                        DropdownMenuItem(
                          value: 50,
                          child: Text('50 / page'),
                        ),
                        DropdownMenuItem(
                          value: 100,
                          child: Text('100 / page'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val == null) return;
                        setState(() => _limit = val);
                        _load(1);
                      },
                    ),
                    TextButton.icon(
                      onPressed: _resetFilters,
                      icon: const Icon(
                        Icons.restart_alt_rounded,
                        size: 16,
                        color: Color(0xFF10B981),
                      ),
                      label: const Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Directory Table Card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(themeState.borderRadius),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                              child: Text(
                            'Customers (${AppFormatters.formatNumber(_total)} matching)',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? const Color(0xFFF8FAFC)
                                  : const Color(0xFF0F172A),
                            ),
                          )),
                          if (_loading)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF10B981),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Color(0xFFEF4444),
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _rows.isNotEmpty || _total > 0
                                    ? 'Could not refresh customers. Showing the previous results. $_error'
                                    : 'Customers could not be loaded. $_error',
                                style: const TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _load(_page),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    if (!_loading && _rows.isEmpty && _error == null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 42),
                        child: Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.person_search_rounded,
                                size: 40,
                                color: isDark
                                    ? const Color(0xFF64748B)
                                    : const Color(0xFF94A3B8),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No customers match the current filters.',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (_rows.isNotEmpty && isCompact)
                      for (final row in _rows)
                        _buildCompactCustomer(context, row, borderColor)
                    else if (_rows.isNotEmpty)
                      _buildCustomersTable(
                        context,
                        isDark: isDark,
                        borderColor: borderColor,
                        wellColor: wellColor,
                      ),
                    if (_total > 0)
                      _buildPaginationFooter(
                        isDark: isDark,
                        borderColor: borderColor,
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKpiStrip({
    required double maxWidth,
    required ThemeState themeState,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required int totalCustomers,
    required int activeCount,
    required int blockedCount,
    required int suspendedCount,
    required int verifiedPhoneCount,
  }) {
    final cards = [
      DashboardMetric(
        label: 'Total customers',
        value: AppFormatters.formatNumber(totalCustomers),
        detail: 'All registered shoppers',
        icon: Icons.groups_rounded,
        color: const Color(0xFF3B82F6),
        selected: _accountStatus == null && _isPhoneVerified == null,
        onTap: _resetFilters,
      ),
      DashboardMetric(
        label: 'Active accounts',
        value: AppFormatters.formatNumber(activeCount),
        detail: 'Click to filter active',
        icon: Icons.verified_user_rounded,
        color: const Color(0xFF10B981),
        selected: _accountStatus == 'ACTIVE',
        onTap: () {
          setState(() =>
              _accountStatus = _accountStatus == 'ACTIVE' ? null : 'ACTIVE');
          _load(1);
        },
      ),
      DashboardMetric(
        label: 'Blocked accounts',
        value: AppFormatters.formatNumber(blockedCount),
        detail: 'Temporarily blocked',
        icon: Icons.block_rounded,
        color: const Color(0xFFF59E0B),
        selected: _accountStatus == 'BLOCKED',
        onTap: () {
          setState(() =>
              _accountStatus = _accountStatus == 'BLOCKED' ? null : 'BLOCKED');
          _load(1);
        },
      ),
      DashboardMetric(
        label: 'Suspended accounts',
        value: AppFormatters.formatNumber(suspendedCount),
        detail: 'Permanent; eligible for deletion',
        icon: Icons.person_off_rounded,
        color: const Color(0xFFEF4444),
        selected: _accountStatus == 'SUSPENDED',
        onTap: () {
          setState(() => _accountStatus =
              _accountStatus == 'SUSPENDED' ? null : 'SUSPENDED');
          _load(1);
        },
      ),
      DashboardMetric(
        label: 'Phone verified',
        value: AppFormatters.formatNumber(verifiedPhoneCount),
        detail: 'OTP-verified numbers',
        icon: Icons.phonelink_lock_rounded,
        color: const Color(0xFF8B5CF6),
        selected: _isPhoneVerified == true,
        onTap: () {
          setState(
              () => _isPhoneVerified = _isPhoneVerified == true ? null : true);
          _load(1);
        },
      ),
    ];

    if (maxWidth >= 1060) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: cards
          .map((c) =>
              SizedBox(width: maxWidth >= 560 ? 250 : maxWidth - 40, child: c))
          .toList(),
    );
  }

  Widget _buildDropdownFilter<T>({
    required T value,
    required Color wellColor,
    required Color borderColor,
    required bool isDark,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: wellColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: DropdownButtonHideUnderline(
        child: IntrinsicWidth(
            child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          dropdownColor: isDark ? const Color(0xFF141A17) : Colors.white,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
          ),
          items: items,
          onChanged: onChanged,
        )),
      ),
    );
  }

  Widget _buildCompactCustomer(
    BuildContext context,
    Map<String, dynamic> row,
    Color borderColor,
  ) {
    final id = _text(row['_id']);
    final status = (_text(row['accountStatus']).isEmpty
            ? 'ACTIVE'
            : _text(row['accountStatus']))
        .toUpperCase();
    final verified = row['isPhoneVerified'] == true;
    final address = row['defaultAddress'];
    final location = address is Map
        ? _join([address['city'], address['state'], address['pincode']], ', ')
        : '';
    final orders = (row['totalOrders'] as num?)?.toInt() ?? 0;
    final joined = DateTime.tryParse(_text(row['createdAt']));
    final theme = Theme.of(context);
    return InkWell(
      onTap: () => context.push(
        '${RoutePaths.customers}/${Uri.encodeComponent(id)}',
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: borderColor)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_customerName(row), style: theme.textTheme.titleSmall),
                  for (final detail in [
                    _text(row['phoneNumber']),
                    _text(row['email']),
                    location,
                  ])
                    if (detail.isNotEmpty) Text(detail),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _statusPill(status, _accountStatusColor(status)),
                      _statusPill(
                        verified ? 'Phone verified' : 'Phone unverified',
                        verified
                            ? const Color(0xFF10B981)
                            : theme.colorScheme.outline,
                      ),
                      if (row['isProfileComplete'] == true)
                        _statusPill(
                            'Profile complete', const Color(0xFF3B82F6)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${AppFormatters.formatNumber(orders)} orders'
                    '${joined == null ? '' : ' · Joined ${AppFormatters.formatDate(joined)}'}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomersTable(
    BuildContext context, {
    required bool isDark,
    required Color borderColor,
    required Color wellColor,
  }) {
    return LayoutBuilder(
      builder: (context, tableConstraints) {
        final tableWidth = tableConstraints.maxWidth < 1020
            ? 1020.0
            : tableConstraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: wellColor,
                    border: Border(
                      top: BorderSide(color: borderColor),
                      bottom: BorderSide(color: borderColor),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          'CUSTOMER',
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
                          'LOCATION',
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
                          'VERIFICATION',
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
                          'STATUS',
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
                          'ORDERS',
                          textAlign: TextAlign.center,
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
                          'JOINED',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Text(
                          'ACTIONS',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (int i = 0; i < _rows.length; i++)
                  _buildCustomerRow(
                    context,
                    _rows[i],
                    isEven: i.isEven,
                    isDark: isDark,
                    borderColor: borderColor,
                    wellColor: wellColor,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomerRow(
    BuildContext context,
    Map<String, dynamic> row, {
    required bool isEven,
    required bool isDark,
    required Color borderColor,
    required Color wellColor,
  }) {
    final id = _text(row['_id']);
    final name = _customerName(row);
    final phone = _text(row['phoneNumber']);
    final email = _text(row['email']);
    final status = _text(row['accountStatus']).isEmpty
        ? 'ACTIVE'
        : _text(row['accountStatus']).toUpperCase();
    final isPhoneVerified = row['isPhoneVerified'] == true;
    final isProfileComplete = row['isProfileComplete'] == true;
    final totalOrders = (row['totalOrders'] as num?)?.toInt() ?? 0;
    final addressCount = (row['addressCount'] as num?)?.toInt() ?? 0;
    final defaultAddr = row['defaultAddress'] is Map
        ? Map<String, dynamic>.from(row['defaultAddress'] as Map)
        : null;
    final locationText = defaultAddr != null
        ? _join([defaultAddr['city'], defaultAddr['state']], ', ')
        : '';
    final pincode = defaultAddr != null ? _text(defaultAddr['pincode']) : '';
    final createdAt = DateTime.tryParse(_text(row['createdAt']));

    return InkWell(
      onTap: () => context.push(
        '${RoutePaths.customers}/${Uri.encodeComponent(id)}',
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isEven
              ? Colors.transparent
              : wellColor.withValues(alpha: isDark ? 0.35 : 0.6),
          border: Border(
            bottom: BorderSide(
              color: borderColor.withValues(alpha: 0.7),
              width: 0.8,
            ),
          ),
        ),
        child: Row(
          children: [
            // CUSTOMER
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        name[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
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
                                phone.isNotEmpty
                                    ? phone
                                    : (email.isNotEmpty ? email : id),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            if (phone.isNotEmpty) ...[
                              const SizedBox(width: 5),
                              InkWell(
                                onTap: () => _copyText(
                                  context,
                                  phone,
                                  'Phone number',
                                ),
                                child: const Icon(
                                  Icons.copy_rounded,
                                  size: 12,
                                  color: Color(0xFF64748B),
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
            ),

            // LOCATION
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    locationText.isNotEmpty ? locationText : 'No address',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: locationText.isNotEmpty
                          ? (isDark
                              ? const Color(0xFFE2E8F0)
                              : const Color(0xFF1E293B))
                          : (isDark
                              ? const Color(0xFF64748B)
                              : const Color(0xFF94A3B8)),
                    ),
                  ),
                  if (pincode.isNotEmpty || addressCount > 0)
                    Text(
                      _join([
                        if (pincode.isNotEmpty) 'PIN $pincode',
                        if (addressCount > 0) '$addressCount saved',
                      ], ' · '),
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

            // VERIFICATION
            Expanded(
              flex: 2,
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _statusPill(
                    isPhoneVerified ? 'Verified' : 'Unverified',
                    isPhoneVerified
                        ? const Color(0xFF10B981)
                        : const Color(0xFF94A3B8),
                    icon: isPhoneVerified
                        ? Icons.verified_rounded
                        : Icons.pending_outlined,
                  ),
                  if (isProfileComplete)
                    _statusPill('Complete', const Color(0xFF3B82F6)),
                ],
              ),
            ),

            // STATUS
            Expanded(
              flex: 1,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _statusPill(status, _accountStatusColor(status)),
              ),
            ),

            // ORDERS
            Expanded(
              flex: 1,
              child: Center(
                child: Text(
                  AppFormatters.formatNumber(totalOrders),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ),

            // JOINED
            Expanded(
              flex: 1,
              child: Text(
                createdAt != null ? AppFormatters.formatDate(createdAt) : '—',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ),

            // ACTIONS
            SizedBox(
              width: 96,
              child: Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => context.push(
                    '${RoutePaths.customers}/${Uri.encodeComponent(id)}',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF10B981),
                    side: BorderSide(
                      color: const Color(0xFF10B981).withValues(alpha: 0.4),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  icon: const Icon(Icons.visibility_outlined, size: 13),
                  label: const Text(
                    'Inspect',
                    style:
                        TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationFooter({
    required bool isDark,
    required Color borderColor,
  }) {
    final start = (_page - 1) * _limit + 1;
    final end = (_page - 1) * _limit + _rows.length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            'Showing ${AppFormatters.formatNumber(start)}–${AppFormatters.formatNumber(end)} of ${AppFormatters.formatNumber(_total)} customers',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'First page',
                onPressed: _page > 1 && !_loading ? () => _load(1) : null,
                icon: const Icon(Icons.first_page_rounded, size: 18),
              ),
              IconButton(
                tooltip: 'Previous page',
                onPressed:
                    _page > 1 && !_loading ? () => _load(_page - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Page $_page of $_pages',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next page',
                onPressed:
                    _page < _pages && !_loading ? () => _load(_page + 1) : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
              ),
              IconButton(
                tooltip: 'Last page',
                onPressed:
                    _page < _pages && !_loading ? () => _load(_pages) : null,
                icon: const Icon(Icons.last_page_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class CustomerDetailsView extends StatelessWidget {
  const CustomerDetailsView({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
        key: ValueKey(id),
        create: (context) =>
            CustomerDetailCubit(context.read<BhandarRepository>(), id)
              ..loadProfile()
              ..loadOrders(1),
        child: _CustomerDetailsScreen(id: id),
      );
}

class _CustomerDetailsScreen extends StatefulWidget {
  const _CustomerDetailsScreen({required this.id});
  final String id;

  @override
  State<_CustomerDetailsScreen> createState() => _CustomerDetailsViewState();
}

class _CustomerDetailsViewState extends State<_CustomerDetailsScreen> {
  CustomerDetailCubit get _detail => context.read<CustomerDetailCubit>();
  Map<String, dynamic>? get _customer => _detail.state.profile.data;
  bool get _loadingProfile => _detail.state.profile.loading;
  String? get _profileError => _detail.state.profile.error;
  CustomerOrdersPage? get _ordersPage => _detail.state.orders.data;
  bool get _loadingOrders => _detail.state.orders.loading;
  String? get _ordersError => _detail.state.orders.error;
  int get _page => _detail.state.page;

  bool _saving = false;
  int _mutationRequestId = 0;

  Future<void> _loadProfile() => _detail.loadProfile();
  Future<void> _loadOrders(int page) => _detail.loadOrders(page);

  Future<void> _runCustomerMutation(
    Future<Map<String, dynamic>> Function() action,
    String successMessage,
  ) async {
    if (_saving) return;
    final customerId = widget.id;
    final mutationId = ++_mutationRequestId;
    setState(() => _saving = true);
    try {
      final updated = Map<String, dynamic>.from(await action());
      if (!mounted ||
          customerId != widget.id ||
          mutationId != _mutationRequestId) {
        return;
      }
      if (!updated.containsKey('note') &&
          _customer != null &&
          _customer!.containsKey('note')) {
        updated['note'] = _customer!['note'];
      }
      if (!mounted) return;
      _detail.applyProfile(updated);
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(successMessage),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted ||
          customerId != widget.id ||
          mutationId != _mutationRequestId) {
        return;
      }
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _changeStatus(String nextStatus) async {
    final normalized = nextStatus.toUpperCase();
    if (!const {'ACTIVE', 'BLOCKED', 'SUSPENDED'}.contains(normalized)) return;
    final title = switch (normalized) {
      'ACTIVE' => 'Unblock this customer?',
      'BLOCKED' => 'Temporarily block this customer?',
      _ => 'Permanently suspend this customer?',
    };
    final body = switch (normalized) {
      'ACTIVE' =>
        'The customer can sign in again. Previous sessions were revoked, so they must sign in again.',
      'BLOCKED' =>
        'The customer will be logged out on all devices and cannot sign in. They will see: “Your account is blocked. Contact support to access.” You can unblock them later.',
      _ =>
        'This is permanent and cannot be reversed. The customer will be logged out on all devices and cannot sign in. Their customer record remains stored; only a suspended account can later be permanently deleted. Order history remains available.',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel')),
          FilledButton(
            style: normalized == 'SUSPENDED'
                ? FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444))
                : null,
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(normalized == 'ACTIVE' ? 'Unblock' : normalized),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runCustomerMutation(
      () => context
          .read<BhandarRepository>()
          .updateCustomerStatus(widget.id, normalized),
      normalized == 'ACTIVE'
          ? 'Customer unblocked. They must sign in again.'
          : normalized == 'BLOCKED'
              ? 'Customer blocked and all sessions revoked.'
              : 'Customer permanently suspended.',
    );
  }

  Future<void> _permanentlyDeleteCustomer() async {
    var confirmationText = '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('Permanently delete customer?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This cannot be undone. The customer account, cart, wishlist, and reviews will be removed. Linked orders, customer and shipping snapshots, and financial history will remain.',
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (value) =>
                    setDialogState(() => confirmationText = value),
                decoration:
                    const InputDecoration(labelText: 'Type DELETE to confirm'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444)),
              onPressed: confirmationText.trim() == 'DELETE'
                  ? () => Navigator.pop(dialogContext, true)
                  : null,
              child: const Text('Delete permanently'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await context
          .read<BhandarRepository>()
          .permanentlyDeleteCustomer(widget.id);
      if (!mounted) return;
      setState(() => _saving = false);
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Customer permanently deleted. Order history retained.')));
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFEF4444)));
    }
  }

  Future<void> _editProfile(Map<String, dynamic> customer) async {
    final firstCtrl = TextEditingController(text: _text(customer['firstName']));
    final lastCtrl = TextEditingController(text: _text(customer['lastName']));
    final emailCtrl = TextEditingController(text: _text(customer['email']));
    var lang = _text(customer['preferredLanguage']).isEmpty
        ? 'en'
        : _text(customer['preferredLanguage']);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Customer Profile'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: firstCtrl,
                  decoration: const InputDecoration(labelText: 'First Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: lastCtrl,
                  decoration: const InputDecoration(labelText: 'Last Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: lang == 'hi' ? 'hi' : 'en',
                  decoration:
                      const InputDecoration(labelText: 'Preferred Language'),
                  items: const [
                    DropdownMenuItem(value: 'en', child: Text('English (en)')),
                    DropdownMenuItem(value: 'hi', child: Text('Hindi (hi)')),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => lang = v);
                  },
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
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );

    final body = {
      'firstName': firstCtrl.text.trim(),
      'lastName': lastCtrl.text.trim(),
      'email': emailCtrl.text.trim(),
      'preferredLanguage': lang,
    };
    firstCtrl.dispose();
    lastCtrl.dispose();
    emailCtrl.dispose();

    if (saved != true || !mounted) return;
    await _runCustomerMutation(
      () => context.read<BhandarRepository>().updateCustomer(widget.id, body),
      'Customer profile updated.',
    );
  }

  Future<void> _editNote(Map<String, dynamic> customer) async {
    final noteCtrl = TextEditingController(text: _text(customer['note']));
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Edit Internal Admin Note'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: noteCtrl,
            maxLength: 2000,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Add internal support or moderation notes...',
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
            child: const Text('Save Note'),
          ),
        ],
      ),
    );
    final noteValue = noteCtrl.text.trim();
    noteCtrl.dispose();

    if (saved != true || !mounted) return;
    await _runCustomerMutation(
      () => context
          .read<BhandarRepository>()
          .updateCustomerNote(widget.id, noteValue),
      'Internal note saved.',
    );
  }

  Future<void> _openAddressDialog({Map<String, dynamic>? existing}) async {
    final customer = _customer ?? const <String, dynamic>{};
    final firstCtrl = TextEditingController(
      text: _text(existing?['firstName']).isNotEmpty
          ? _text(existing?['firstName'])
          : _text(customer['firstName']),
    );
    final lastCtrl = TextEditingController(
      text: _text(existing?['lastName']).isNotEmpty
          ? _text(existing?['lastName'])
          : _text(customer['lastName']),
    );
    final phoneCtrl = TextEditingController(
      text: _text(existing?['phoneNumber']).isNotEmpty
          ? _text(existing?['phoneNumber'])
          : _text(customer['phoneNumber']),
    );
    final line1Ctrl =
        TextEditingController(text: _text(existing?['addressLine1']));
    final line2Ctrl =
        TextEditingController(text: _text(existing?['addressLine2']));
    final villageCtrl =
        TextEditingController(text: _text(existing?['villageArea']));
    final cityCtrl = TextEditingController(text: _text(existing?['city']));
    final stateCtrl = TextEditingController(text: _text(existing?['state']));
    final pinCtrl = TextEditingController(text: _text(existing?['pincode']));
    var isDefault = existing?['isDefault'] == true;
    String? errorMsg;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Address' : 'Edit Address'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: firstCtrl,
                          decoration:
                              const InputDecoration(labelText: 'First Name *'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: lastCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Last Name'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Phone Number *'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: line1Ctrl,
                    decoration:
                        const InputDecoration(labelText: 'Address Line 1 *'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: line2Ctrl,
                    decoration:
                        const InputDecoration(labelText: 'Address Line 2'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: villageCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Village / Area'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: cityCtrl,
                          decoration:
                              const InputDecoration(labelText: 'City *'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stateCtrl,
                          decoration:
                              const InputDecoration(labelText: 'State *'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: pinCtrl,
                    maxLength: 6,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: '6-digit PIN Code *'),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Set as default address'),
                    value: isDefault,
                    onChanged: (v) =>
                        setDialogState(() => isDefault = v == true),
                  ),
                  if (errorMsg != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        errorMsg!,
                        style: const TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 12,
                        ),
                      ),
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
                if (firstCtrl.text.trim().isEmpty ||
                    phoneCtrl.text.trim().isEmpty ||
                    line1Ctrl.text.trim().isEmpty ||
                    cityCtrl.text.trim().isEmpty ||
                    stateCtrl.text.trim().isEmpty ||
                    !RegExp(r'^\d{6}$').hasMatch(pinCtrl.text.trim())) {
                  setDialogState(() => errorMsg =
                      'Please fill all required fields and a 6-digit PIN code.');
                  return;
                }
                Navigator.pop(dialog, true);
              },
              child: Text(existing == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );

    final body = {
      'firstName': firstCtrl.text.trim(),
      'lastName': lastCtrl.text.trim(),
      'phoneNumber': phoneCtrl.text.trim(),
      'addressLine1': line1Ctrl.text.trim(),
      'addressLine2': line2Ctrl.text.trim(),
      'villageArea': villageCtrl.text.trim(),
      'city': cityCtrl.text.trim(),
      'state': stateCtrl.text.trim(),
      'country': 'IN',
      'pincode': pinCtrl.text.trim(),
      'isDefault': isDefault,
    };

    firstCtrl.dispose();
    lastCtrl.dispose();
    phoneCtrl.dispose();
    line1Ctrl.dispose();
    line2Ctrl.dispose();
    villageCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();

    if (saved != true || !mounted) return;
    final addressId = _text(existing?['_id']);
    if (addressId.isEmpty) {
      await _runCustomerMutation(
        () => context
            .read<BhandarRepository>()
            .addCustomerAddress(widget.id, body),
        'Address added.',
      );
    } else {
      await _runCustomerMutation(
        () => context
            .read<BhandarRepository>()
            .updateCustomerAddress(widget.id, addressId, body),
        'Address updated.',
      );
    }
  }

  Future<void> _deleteAddress(String addressId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete Address?'),
        content: const Text('This will remove the saved address.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runCustomerMutation(
      () => context
          .read<BhandarRepository>()
          .deleteCustomerAddress(widget.id, addressId),
      'Address deleted.',
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<CustomerDetailCubit>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final cardColor = isDark ? const Color(0xFF141A17) : Colors.white;
    final wellColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);

    final themeState = context.watch<ThemeBloc?>()?.state ?? const ThemeState();
    if (_loadingProfile && _customer == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF10B981)),
      );
    }
    if (_profileError != null && _customer == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 46,
              color: Color(0xFFEF4444),
            ),
            const SizedBox(height: 10),
            Text(_profileError!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadProfile,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final customer = _customer ?? const <String, dynamic>{};
    final name = _customerName(customer);
    final phone = _text(customer['phoneNumber']);
    final email = _text(customer['email']);
    final status = _text(customer['accountStatus']).isEmpty
        ? 'ACTIVE'
        : _text(customer['accountStatus']).toUpperCase();
    final isPhoneVerified = customer['isPhoneVerified'] == true;
    final isEmailVerified = customer['isEmailVerified'] == true;
    final isProfileComplete = customer['isProfileComplete'] == true;
    final totalOrders = (customer['totalOrders'] as num?)?.toInt() ?? 0;
    final lang = _text(customer['preferredLanguage']).isEmpty
        ? 'en'
        : _text(customer['preferredLanguage']);
    final createdAt = DateTime.tryParse(_text(customer['createdAt']));
    final addresses = (customer['addresses'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final stackTwoCol = maxW < 960;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        InkWell(
                          onTap: () => context.canPop()
                              ? context.pop()
                              : context.go(RoutePaths.customers),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: borderColor),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.arrow_back_rounded,
                                  size: 15,
                                  color: Color(0xFF10B981),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Customers',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF10B981),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: Color(0xFF94A3B8),
                        ),
                        Text(
                          name,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFFF8FAFC)
                                : const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              _copyText(context, widget.id, 'Customer ID'),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: borderColor),
                          ),
                          icon: const Icon(Icons.copy_rounded, size: 14),
                          label: const Text('Copy ID',
                              style: TextStyle(fontSize: 12)),
                        ),
                        OutlinedButton.icon(
                          onPressed:
                              _saving ? null : () => _editProfile(customer),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: borderColor),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 14),
                          label: const Text('Edit Profile',
                              style: TextStyle(fontSize: 12)),
                        ),
                        if (status == 'SUSPENDED')
                          OutlinedButton.icon(
                            onPressed:
                                _saving ? null : _permanentlyDeleteCustomer,
                            style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                                side:
                                    const BorderSide(color: Color(0xFFEF4444))),
                            icon: const Icon(Icons.delete_forever_outlined,
                                size: 15),
                            label: const Text('Delete permanently'),
                          ),
                        if (status != 'SUSPENDED')
                          PopupMenuButton<String>(
                            enabled: !_saving,
                            onSelected: _changeStatus,
                            itemBuilder: (_) => [
                              if (status == 'BLOCKED')
                                const PopupMenuItem(
                                    value: 'ACTIVE',
                                    child: Text('Unblock customer')),
                              if (status != 'SUSPENDED')
                                const PopupMenuItem(
                                    value: 'BLOCKED',
                                    child: Text('Block temporarily')),
                              if (status != 'SUSPENDED')
                                const PopupMenuItem(
                                    value: 'SUSPENDED',
                                    child: Text('Suspend permanently')),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: _accountStatusColor(status)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _accountStatusColor(status)
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Status: $status',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _accountStatusColor(status),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.arrow_drop_down_rounded,
                                    size: 16,
                                    color: _accountStatusColor(status),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),

              if (_saving) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(color: Color(0xFF10B981)),
              ],
              const SizedBox(height: 16),

              // Profile Hero Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(themeState.borderRadius),
                  border: Border.all(color: borderColor),
                ),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              const Color(0xFF10B981).withValues(alpha: 0.35),
                        ),
                      ),
                      child: Center(
                        child: Text(
                          name[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF10B981),
                          ),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              name,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? const Color(0xFFF8FAFC)
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                            _statusPill(
                              status,
                              _accountStatusColor(status),
                            ),
                            _statusPill(
                              isPhoneVerified
                                  ? 'Phone Verified'
                                  : 'Phone Unverified',
                              isPhoneVerified
                                  ? const Color(0xFF10B981)
                                  : const Color(0xFF94A3B8),
                            ),
                            if (isEmailVerified)
                              _statusPill(
                                'Email Verified',
                                const Color(0xFF3B82F6),
                              ),
                            if (isProfileComplete)
                              _statusPill(
                                'Profile Complete',
                                const Color(0xFF8B5CF6),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 16,
                          runSpacing: 4,
                          children: [
                            if (phone.isNotEmpty)
                              InkWell(
                                onTap: () => _copyText(
                                  context,
                                  phone,
                                  'Phone number',
                                ),
                                child: Text(
                                  'Phone: $phone',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? const Color(0xFFCBD5E1)
                                        : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            if (email.isNotEmpty)
                              Text(
                                'Email: $email',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark
                                      ? const Color(0xFFCBD5E1)
                                      : const Color(0xFF475569),
                                ),
                              ),
                            Text(
                              'Language: ${lang.toUpperCase()}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: isDark
                                    ? const Color(0xFF94A3B8)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            if (createdAt != null)
                              Text(
                                'Joined: ${AppFormatters.formatDate(createdAt)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 4 Mini KPI Cards
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _detailStatTile(
                    'TOTAL ORDERS',
                    AppFormatters.formatNumber(totalOrders),
                    const Color(0xFF10B981),
                    cardColor,
                    borderColor,
                    isDark,
                    themeState,
                  ),
                  _detailStatTile(
                    'SAVED ADDRESSES',
                    AppFormatters.formatNumber(addresses.length),
                    const Color(0xFF3B82F6),
                    cardColor,
                    borderColor,
                    isDark,
                    themeState,
                  ),
                  _detailStatTile(
                    'ACCOUNT STATUS',
                    status,
                    _accountStatusColor(status),
                    cardColor,
                    borderColor,
                    isDark,
                    themeState,
                  ),
                  _detailStatTile(
                    'PROFILE STATUS',
                    isProfileComplete ? 'Complete' : 'Incomplete',
                    isProfileComplete
                        ? const Color(0xFF8B5CF6)
                        : const Color(0xFFF59E0B),
                    cardColor,
                    borderColor,
                    isDark,
                    themeState,
                  ),
                ],
              ),

              const SizedBox(height: 16),

              if (stackTwoCol)
                Column(
                  children: [
                    _buildNotesAndAddressesColumn(
                      context,
                      customer: customer,
                      addresses: addresses,
                      cardColor: cardColor,
                      wellColor: wellColor,
                      borderColor: borderColor,
                      isDark: isDark,
                      themeState: themeState,
                    ),
                    const SizedBox(height: 16),
                    _buildOrdersHistoryCard(
                      context,
                      cardColor: cardColor,
                      wellColor: wellColor,
                      borderColor: borderColor,
                      isDark: isDark,
                      themeState: themeState,
                    ),
                  ],
                )
              else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: _buildNotesAndAddressesColumn(
                        context,
                        customer: customer,
                        addresses: addresses,
                        cardColor: cardColor,
                        wellColor: wellColor,
                        borderColor: borderColor,
                        isDark: isDark,
                        themeState: themeState,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 7,
                      child: _buildOrdersHistoryCard(
                        context,
                        cardColor: cardColor,
                        wellColor: wellColor,
                        borderColor: borderColor,
                        isDark: isDark,
                        themeState: themeState,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _detailStatTile(
    String label,
    String value,
    Color accent,
    Color cardColor,
    Color borderColor,
    bool isDark,
    ThemeState themeState,
  ) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(themeState.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesAndAddressesColumn(
    BuildContext context, {
    required Map<String, dynamic> customer,
    required List<Map<String, dynamic>> addresses,
    required Color cardColor,
    required Color wellColor,
    required Color borderColor,
    required bool isDark,
    required ThemeState themeState,
  }) {
    final note = _text(customer['note']);
    return Column(
      children: [
        // Internal Admin Note
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(themeState.borderRadius),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'Internal Admin Note',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFFF8FAFC)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _saving ? null : () => _editNote(customer),
                    icon: const Icon(Icons.edit_outlined, size: 14),
                    label:
                        const Text('Edit Note', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: wellColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  note.isNotEmpty
                      ? note
                      : 'No internal admin notes for this customer.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: note.isNotEmpty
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
        ),

        const SizedBox(height: 16),

        // Saved Addresses Book
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(themeState.borderRadius),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'Saved Addresses (${addresses.length})',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFFF8FAFC)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _saving ? null : () => _openAddressDialog(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 15),
                    label: const Text('Add', style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (addresses.isEmpty)
                Text(
                  'No saved addresses on file.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark
                        ? const Color(0xFF64748B)
                        : const Color(0xFF94A3B8),
                  ),
                )
              else
                for (int i = 0; i < addresses.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _buildAddressItem(
                    addresses[i],
                    wellColor: wellColor,
                    borderColor: borderColor,
                    isDark: isDark,
                  ),
                ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAddressItem(
    Map<String, dynamic> address, {
    required Color wellColor,
    required Color borderColor,
    required bool isDark,
  }) {
    final addressId = _text(address['_id']);
    final isDefault = address['isDefault'] == true;
    final fullAddress = _join([
      address['addressLine1'],
      address['addressLine2'],
      address['villageArea'],
      address['city'],
      address['state'],
      address['pincode'],
      address['country'],
    ], ', ');
    final recipient = _join([
      _join([address['firstName'], address['lastName']], ' '),
      address['phoneNumber'],
    ], ' · ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: wellColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDefault
              ? const Color(0xFF10B981).withValues(alpha: 0.5)
              : borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  recipient,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
              if (isDefault)
                _statusPill('Default', const Color(0xFF10B981))
              else if (addressId.isNotEmpty)
                TextButton(
                  onPressed: _saving
                      ? null
                      : () => _runCustomerMutation(
                            () => context
                                .read<BhandarRepository>()
                                .updateCustomerAddress(
                                    widget.id, addressId, {'isDefault': true}),
                            'Default address updated.',
                          ),
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Set Default',
                    style: TextStyle(fontSize: 11, color: Color(0xFF10B981)),
                  ),
                ),
              if (addressId.isNotEmpty) ...[
                IconButton(
                  tooltip: 'Edit address',
                  onPressed: _saving
                      ? null
                      : () => _openAddressDialog(existing: address),
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
                IconButton(
                  tooltip: 'Delete address',
                  onPressed: _saving ? null : () => _deleteAddress(addressId),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 15,
                    color: Color(0xFFEF4444),
                  ),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            fullAddress,
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersHistoryCard(
    BuildContext context, {
    required Color cardColor,
    required Color wellColor,
    required Color borderColor,
    required bool isDark,
    required ThemeState themeState,
  }) {
    final rows = _ordersPage?.rows ?? const [];
    final pages = (_ordersPage?.pages ?? 1) < 1 ? 1 : (_ordersPage?.pages ?? 1);
    final total = _ordersPage?.total ?? 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(themeState.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                'Order History (${AppFormatters.formatNumber(total)})',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? const Color(0xFFF8FAFC)
                      : const Color(0xFF0F172A),
                ),
              ),
              if (_loadingOrders)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF10B981),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_ordersError != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    _ordersError!,
                    style: const TextStyle(color: Color(0xFFEF4444)),
                  ),
                ),
                TextButton(
                  onPressed: () => _loadOrders(_page),
                  child: const Text('Retry'),
                ),
              ],
            )
          else if (!_loadingOrders && rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No orders placed by this customer yet.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            )
          else ...[
            LayoutBuilder(
              builder: (context, tableConstraints) {
                final tableWidth = tableConstraints.maxWidth < 560
                    ? 560.0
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
                                vertical: 9,
                              ),
                              color: wellColor,
                              child: const Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      'ORDER #',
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
                                      'PAYMENT',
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
                                      'TOTAL',
                                      textAlign: TextAlign.right,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 72),
                                ],
                              ),
                            ),
                            for (int i = 0; i < rows.length; i++)
                              _buildOrderRow(
                                context,
                                rows[i],
                                isEven: i.isEven,
                                isDark: isDark,
                                wellColor: wellColor,
                                borderColor: borderColor,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            if (pages > 1 || _page > 1) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Previous page',
                    onPressed: _page > 1 && !_loadingOrders
                        ? () => _loadOrders(_page - 1)
                        : null,
                    icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  ),
                  Text(
                    'Page $_page of $pages',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next page',
                    onPressed: _page < pages && !_loadingOrders
                        ? () => _loadOrders(_page + 1)
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildOrderRow(
    BuildContext context,
    Map<String, dynamic> row, {
    required bool isEven,
    required bool isDark,
    required Color wellColor,
    required Color borderColor,
  }) {
    final id = _text(row['_id']);
    final orderNum =
        _text(row['orderNumber']).isEmpty ? id : _text(row['orderNumber']);
    final date = DateTime.tryParse(_text(row['placedAt'] ?? row['createdAt']));
    final overallStatus = _text(row['overallStatus']);
    final payment = row['payment'] is Map ? row['payment'] as Map : const {};
    final payType = _text(payment['paymentType']);
    final payStatus = _text(payment['status']);
    final total = (row['financialSummary'] as Map?)?['currentOrderTotal'];

    return InkWell(
      onTap: () =>
          context.push('${RoutePaths.orders}/${Uri.encodeComponent(id)}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isEven
              ? Colors.transparent
              : wellColor.withValues(alpha: isDark ? 0.35 : 0.6),
          border: Border(
            top: BorderSide(
              color: borderColor.withValues(alpha: 0.6),
              width: 0.8,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    orderNum,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF10B981),
                    ),
                  ),
                  if (date != null)
                    Text(
                      AppFormatters.formatDate(date),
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
            Expanded(
              flex: 2,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _statusPill(
                  overallStatus.isEmpty ? 'PENDING' : overallStatus,
                  _orderStatusColor(overallStatus),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                _join([payType, payStatus], ' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF475569),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                total is num
                    ? AppFormatters.formatCurrency(total.toDouble())
                    : '—',
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? const Color(0xFFF8FAFC)
                      : const Color(0xFF0F172A),
                ),
              ),
            ),
            SizedBox(
              width: 72,
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context
                      .push('${RoutePaths.orders}/${Uri.encodeComponent(id)}'),
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                  ),
                  child: const Text(
                    'View',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF10B981),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
