import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils/formatters.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../logic/coupons/coupon_bloc.dart';
import '../../logic/coupons/coupon_event.dart';
import '../../logic/coupons/coupon_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/coupon_model.dart';
import '../widgets/custom_table.dart';
import '../widgets/dashboard/dashboard_components.dart';
import '../widgets/status_badge.dart';

const _statuses = ['ACTIVE', 'INACTIVE', 'SCHEDULED', 'EXPIRED'];

class CouponsView extends StatefulWidget {
  const CouponsView({super.key});

  @override
  State<CouponsView> createState() => _CouponsViewState();
}

class _CouponsViewState extends State<CouponsView> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _search = '';
  String? _status;
  bool _deleting = false;

  void _load([int page = 1]) => context.read<CouponBloc>().add(
        LoadCoupons(page: page, search: _search, status: _status),
      );

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _resetFilters() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _search = '';
      _status = null;
    });
    _load(1);
  }

  Future<void> _edit(int page, [CouponModel? coupon]) async {
    final repository = context.read<CouponBloc>().repository;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CouponEditor(repository: repository, coupon: coupon),
    );
    if (mounted && saved == true) _load(coupon == null ? 1 : page);
  }

  Future<void> _delete(CouponModel coupon, int page) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
          ),
        ),
        title: Text('Delete ${coupon.code}?'),
        content: const Text(
          'Customers will no longer be able to apply this coupon.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting = true);
    try {
      await context.read<CouponBloc>().repository.deleteCoupon(coupon.id);
      if (mounted) _load(page);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString()),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Widget _buildStatusBadge(String effectiveStatus) {
    switch (effectiveStatus.toUpperCase()) {
      case 'ACTIVE':
        return StatusBadge.success('ACTIVE');
      case 'SCHEDULED':
        return StatusBadge.info('SCHEDULED');
      case 'INACTIVE':
        return StatusBadge.warning('INACTIVE');
      case 'EXPIRED':
        return StatusBadge.danger('EXPIRED');
      default:
        return StatusBadge.neutral(effectiveStatus);
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeState = context.watch<ThemeBloc?>()?.state ?? const ThemeState();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final cardColor = isDark ? const Color(0xFF141A17) : Colors.white;
    final wellColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);

    return BlocBuilder<CouponBloc, CouponState>(
      builder: (context, state) {
        final summary = state.summary;
        final totalCoupons = summary?.totalCoupons ?? state.total;
        final activeCount = summary?.activeCount ??
            state.coupons.where((c) => c.effectiveStatus == 'ACTIVE').length;
        final scheduledCount = summary?.scheduledCount ??
            state.coupons.where((c) => c.effectiveStatus == 'SCHEDULED').length;
        final inactiveCount = summary?.inactiveCount ??
            state.coupons.where((c) => c.effectiveStatus == 'INACTIVE').length;
        final expiredCount = summary?.expiredCount ??
            state.coupons.where((c) => c.effectiveStatus == 'EXPIRED').length;
        final totalRedemptions = summary?.totalRedemptions ??
            state.coupons.fold<int>(0, (sum, c) => sum + c.timesUsed);

        return LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final isCompact = maxW < 760;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      borderRadius:
                          BorderRadius.circular(themeState.borderRadius),
                      border: Border.all(color: borderColor),
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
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
                                  Icons.local_offer_rounded,
                                  size: 20,
                                  color: Color(0xFF10B981),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Flexible(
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
                                          'Promotions & Discount Coupons',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: isDark
                                                ? const Color(0xFFF8FAFC)
                                                : const Color(0xFF0F172A),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF10B981)
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                            border: Border.all(
                                              color: const Color(0xFF10B981)
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Text(
                                            '${AppFormatters.formatNumber(totalCoupons)} Coupons',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF10B981),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Create, schedule & manage promo codes · ${AppFormatters.formatNumber(totalRedemptions)} total redemptions',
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
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed:
                                    state.status == CouponStateStatus.loading
                                        ? null
                                        : () => _load(state.page),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: borderColor),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon:
                                    const Icon(Icons.refresh_rounded, size: 15),
                                label: const Text(
                                  'Refresh',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                              ElevatedButton.icon(
                                onPressed:
                                    _deleting ? null : () => _edit(state.page),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF10B981),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                icon: const Icon(Icons.add_rounded, size: 16),
                                label: const Text(
                                  'Create Coupon',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Rainbow KPI Strip
                  _buildKpiStrip(
                    maxWidth: maxW,
                    totalCoupons: totalCoupons,
                    activeCount: activeCount,
                    scheduledCount: scheduledCount,
                    inactiveCount: inactiveCount,
                    expiredCount: expiredCount,
                    totalRedemptions: totalRedemptions,
                  ),

                  const SizedBox(height: 16),

                  // Search & Filter Bar
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius:
                          BorderRadius.circular(themeState.borderRadius),
                      border: Border.all(color: borderColor),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: isCompact ? maxW - 68 : 300,
                          child: TextField(
                            controller: _searchController,
                            maxLength: 64,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              hintText: 'Search coupon code...',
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
                              counterText: '',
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
                            onChanged: (value) {
                              _search = value;
                              _debounce?.cancel();
                              _debounce = Timer(
                                const Duration(milliseconds: 300),
                                _load,
                              );
                            },
                          ),
                        ),
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: wellColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: borderColor),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _status ?? '',
                              dropdownColor: isDark
                                  ? const Color(0xFF141A17)
                                  : Colors.white,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? const Color(0xFFF8FAFC)
                                    : const Color(0xFF0F172A),
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text('All statuses'),
                                ),
                                for (final status in _statuses)
                                  DropdownMenuItem(
                                    value: status,
                                    child: Text(status),
                                  ),
                              ],
                              onChanged: (value) {
                                _debounce?.cancel();
                                setState(
                                    () => _status = value == '' ? null : value);
                                _load();
                              },
                            ),
                          ),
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

                  // Table / Loading / Empty / Error State
                  if (state.status == CouponStateStatus.loading ||
                      state.status == CouponStateStatus.initial)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius:
                            BorderRadius.circular(themeState.borderRadius),
                        border: Border.all(color: borderColor),
                      ),
                      child: const LinearProgressIndicator(
                        color: Color(0xFF10B981),
                      ),
                    )
                  else if (state.status == CouponStateStatus.failure)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius:
                            BorderRadius.circular(themeState.borderRadius),
                        border: Border.all(color: borderColor),
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.error_outline_rounded,
                          color: Color(0xFFEF4444),
                        ),
                        title: Text(
                          state.errorMessage ?? 'Could not load coupons',
                        ),
                        trailing: TextButton(
                          onPressed: () => _load(state.page),
                          child: const Text('Retry'),
                        ),
                      ),
                    )
                  else if (state.coupons.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius:
                            BorderRadius.circular(themeState.borderRadius),
                        border: Border.all(color: borderColor),
                      ),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.local_offer_outlined,
                              size: 38,
                              color: isDark
                                  ? const Color(0xFF64748B)
                                  : const Color(0xFF94A3B8),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'No coupons found',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius:
                            BorderRadius.circular(themeState.borderRadius),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                            child: Text(
                              'Coupons List (${AppFormatters.formatNumber(state.total)} matching)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: isDark
                                    ? const Color(0xFFF8FAFC)
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: CustomTable(
                              minWidth: 840,
                              columns: const [
                                TableColumnDef(label: 'Code', flex: 2),
                                TableColumnDef(label: 'Discount', flex: 2),
                                TableColumnDef(
                                    label: 'Minimum purchase', flex: 2),
                                TableColumnDef(label: 'Dates (UTC)', flex: 3),
                                TableColumnDef(label: 'Times used', width: 95),
                                TableColumnDef(label: 'Status', width: 115),
                                TableColumnDef(label: 'Actions', width: 104),
                              ],
                              rows: [
                                for (final coupon in state.coupons)
                                  [
                                    _CouponTicketBadge(
                                      code: coupon.code,
                                      accent: switch (coupon.effectiveStatus
                                          .toUpperCase()) {
                                        'ACTIVE' => const Color(0xFF10B981),
                                        'SCHEDULED' => const Color(0xFF8B5CF6),
                                        'INACTIVE' => const Color(0xFFF59E0B),
                                        'EXPIRED' => const Color(0xFF94A3B8),
                                        _ => const Color(0xFF10B981),
                                      },
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: coupon.code),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Copied code ${coupon.code}',
                                            ),
                                            duration:
                                                const Duration(seconds: 2),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                    ),
                                    Text(
                                      coupon.valueType == 'PERCENTAGE'
                                          ? '${coupon.value}%'
                                          : AppFormatters.formatCurrency(
                                              coupon.value,
                                            ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.formatCurrency(
                                        coupon.minimumPurchase,
                                      ),
                                    ),
                                    Text(
                                      '${_dateLabel(coupon.startDate)} – ${coupon.endDate == null ? 'No end' : _dateLabel(coupon.endDate!)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                    Text(
                                      AppFormatters.formatNumber(
                                        coupon.timesUsed,
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    _buildStatusBadge(coupon.effectiveStatus),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Edit ${coupon.code}',
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                            color: Color(0xFF10B981),
                                          ),
                                          onPressed: _deleting
                                              ? null
                                              : () => _edit(state.page, coupon),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete ${coupon.code}',
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            size: 18,
                                            color: Color(0xFFEF4444),
                                          ),
                                          onPressed: _deleting
                                              ? null
                                              : () =>
                                                  _delete(coupon, state.page),
                                        ),
                                      ],
                                    ),
                                  ],
                              ],
                            ),
                          ),
                          if (state.total > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: borderColor),
                                ),
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 12,
                                runSpacing: 8,
                                children: [
                                  Text(
                                    'Page ${state.page} of ${state.pages} · ${AppFormatters.formatNumber(state.total)} coupons',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Previous page',
                                        icon: const Icon(
                                          Icons.chevron_left_rounded,
                                        ),
                                        onPressed: state.page > 1
                                            ? () => _load(state.page - 1)
                                            : null,
                                      ),
                                      IconButton(
                                        tooltip: 'Next page',
                                        icon: const Icon(
                                          Icons.chevron_right_rounded,
                                        ),
                                        onPressed: state.page < state.pages
                                            ? () => _load(state.page + 1)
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

  Widget _buildKpiStrip({
    required double maxWidth,
    required int totalCoupons,
    required int activeCount,
    required int scheduledCount,
    required int inactiveCount,
    required int expiredCount,
    required int totalRedemptions,
  }) {
    final cards = [
      DashboardMetric(
        label: 'Total coupons',
        value: AppFormatters.formatNumber(totalCoupons),
        detail: '${AppFormatters.formatNumber(totalRedemptions)} redemptions',
        icon: Icons.confirmation_number_outlined,
        color: const Color(0xFF3B82F6),
        selected: _status == null,
        onTap: _resetFilters,
      ),
      DashboardMetric(
        label: 'Active',
        value: AppFormatters.formatNumber(activeCount),
        detail: 'Live on storefront',
        icon: Icons.check_circle_outline_rounded,
        color: const Color(0xFF10B981),
        selected: _status == 'ACTIVE',
        onTap: () {
          setState(() => _status = _status == 'ACTIVE' ? null : 'ACTIVE');
          _load(1);
        },
      ),
      DashboardMetric(
        label: 'Scheduled',
        value: AppFormatters.formatNumber(scheduledCount),
        detail: 'Upcoming start date',
        icon: Icons.schedule_rounded,
        color: const Color(0xFF8B5CF6),
        selected: _status == 'SCHEDULED',
        onTap: () {
          setState(() => _status = _status == 'SCHEDULED' ? null : 'SCHEDULED');
          _load(1);
        },
      ),
      DashboardMetric(
        label: 'Inactive',
        value: AppFormatters.formatNumber(inactiveCount),
        detail: 'Paused by admin',
        icon: Icons.pause_circle_outline_rounded,
        color: const Color(0xFFF59E0B),
        selected: _status == 'INACTIVE',
        onTap: () {
          setState(() => _status = _status == 'INACTIVE' ? null : 'INACTIVE');
          _load(1);
        },
      ),
      DashboardMetric(
        label: 'Expired',
        value: AppFormatters.formatNumber(expiredCount),
        detail: 'Past end date',
        icon: Icons.event_busy_rounded,
        color: const Color(0xFFEF4444),
        selected: _status == 'EXPIRED',
        onTap: () {
          setState(() => _status = _status == 'EXPIRED' ? null : 'EXPIRED');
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
          .map((c) => SizedBox(
                width: maxWidth >= 560 ? 250 : maxWidth - 40,
                child: c,
              ))
          .toList(),
    );
  }
}

String _dateLabel(DateTime date) =>
    date.toUtc().toIso8601String().substring(0, 10);

class _CouponEditor extends StatefulWidget {
  const _CouponEditor({required this.repository, this.coupon});
  final BhandarRepository repository;
  final CouponModel? coupon;

  @override
  State<_CouponEditor> createState() => _CouponEditorState();
}

class _CouponEditorState extends State<_CouponEditor> {
  final _form = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.coupon?.code);
  late final _value =
      TextEditingController(text: widget.coupon?.value.toString());
  late final _minimum =
      TextEditingController(text: widget.coupon?.minimumPurchase.toString());
  late final _start = TextEditingController(
      text: widget.coupon?.startDate.toUtc().toIso8601String());
  late final _end = TextEditingController(
      text: widget.coupon?.endDate?.toUtc().toIso8601String());
  late String _type = widget.coupon?.valueType ?? 'PERCENTAGE';
  late String _status = widget.coupon?.status ?? 'ACTIVE';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_code, _value, _minimum, _start, _end]) {
      controller.dispose();
    }
    super.dispose();
  }

  DateTime? _parseDate(String text, {bool end = false}) {
    final input = text.trim();
    final dateOnly = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(input);
    if (!dateOnly && !input.endsWith('Z')) return null;
    final value = DateTime.tryParse(
        dateOnly ? '${input}T${end ? '23:59:59.999' : '00:00:00'}Z' : input);
    if (value == null || !input.startsWith(_dateLabel(value))) return null;
    return value;
  }

  Future<void> _pickDate(TextEditingController controller,
      {bool end = false}) async {
    final existing =
        _parseDate(controller.text, end: end) ?? DateTime.now().toUtc();
    final picked = await showDatePicker(
      context: context,
      initialDate: existing,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      final formatted = DateTime.utc(picked.year, picked.month, picked.day)
          .toIso8601String()
          .substring(0, 10);
      controller.text = formatted;
    }
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    final start = _parseDate(_start.text);
    final end = _parseDate(_end.text, end: true);
    if (end != null && (start ?? DateTime.now().toUtc()).isAfter(end)) {
      setState(() => _error = 'End date must be on or after the start date.');
      return;
    }
    final body = <String, dynamic>{
      'code': _code.text.trim(),
      'valueType': _type,
      'value': double.parse(_value.text.trim()),
      'minimumPurchase': double.tryParse(_minimum.text.trim()) ?? 0,
      'status': _status,
      if (start != null) 'startDate': start.toIso8601String(),
      'endDate': end?.toIso8601String(),
    };
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.coupon == null) {
        await widget.repository.createCoupon(body);
      } else {
        await widget.repository.updateCoupon(widget.coupon!.id, body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.toString();
        });
      }
    }
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String label,
    String? hint,
    Widget? suffixIcon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    return InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: '',
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF10B981)),
      ),
    );
  }

  Widget _dateField(
    BuildContext context,
    String label,
    TextEditingController controller, {
    bool end = false,
  }) =>
      TextFormField(
        controller: controller,
        enabled: !_saving,
        decoration: _fieldDecoration(
          context,
          label: label,
          hint: 'YYYY-MM-DD or UTC timestamp',
          suffixIcon: IconButton(
            tooltip: 'Pick date',
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            onPressed: _saving ? null : () => _pickDate(controller, end: end),
          ),
        ),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return !end && widget.coupon != null ? 'Enter a start date.' : null;
          }
          return _parseDate(value, end: end) == null
              ? 'Enter a valid date or UTC timestamp.'
              : null;
        },
      );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor),
        ),
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.local_offer_rounded,
                size: 16,
                color: Color(0xFF10B981),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                widget.coupon == null ? 'Create Coupon' : 'Edit Coupon',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _code,
                    enabled: !_saving,
                    maxLength: 64,
                    decoration: _fieldDecoration(
                      context,
                      label: 'Coupon code',
                      hint: 'e.g. KISAN50',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a coupon code.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _type,
                    dropdownColor:
                        isDark ? const Color(0xFF141A17) : Colors.white,
                    decoration:
                        _fieldDecoration(context, label: 'Discount type'),
                    items: const [
                      DropdownMenuItem(
                        value: 'PERCENTAGE',
                        child: Text('Percentage'),
                      ),
                      DropdownMenuItem(
                        value: 'FIXED_AMOUNT',
                        child: Text('Fixed amount'),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _type = value!),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _value,
                    enabled: !_saving,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: _fieldDecoration(
                      context,
                      label: 'Discount value',
                      hint: _type == 'PERCENTAGE' ? '0 - 100' : 'Amount in ₹',
                    ),
                    validator: (value) {
                      final number = double.tryParse(value?.trim() ?? '');
                      if (number == null || !number.isFinite || number < 0) {
                        return 'Enter a non-negative number.';
                      }
                      return _type == 'PERCENTAGE' && number > 100
                          ? 'Enter at most 100%.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _minimum,
                    enabled: !_saving,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: _fieldDecoration(
                      context,
                      label: 'Minimum purchase (₹)',
                      hint: '0',
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final number = double.tryParse(value.trim());
                      return number == null || !number.isFinite || number < 0
                          ? 'Enter a non-negative amount.'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _status,
                    dropdownColor:
                        isDark ? const Color(0xFF141A17) : Colors.white,
                    decoration:
                        _fieldDecoration(context, label: 'Stored status'),
                    items: [
                      for (final status in ['ACTIVE', 'INACTIVE', 'EXPIRED'])
                        DropdownMenuItem(value: status, child: Text(status)),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _status = value!),
                  ),
                  const SizedBox(height: 12),
                  _dateField(context, 'Start date (UTC)', _start),
                  const SizedBox(height: 12),
                  _dateField(context, 'End date (UTC, optional)', _end,
                      end: true),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFEF4444),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF10B981),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
    );
  }
}

class _CouponTicketBadge extends StatelessWidget {
  const _CouponTicketBadge({
    required this.code,
    required this.accent,
    required this.onTap,
  });

  final String code;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Tooltip(
        message: 'Click to copy $code',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: CustomPaint(
            painter: _CouponTicketPainter(accent: accent),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 13,
                    color: accent,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        letterSpacing: 0.6,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.copy_rounded,
                    size: 11,
                    color: accent.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CouponTicketPainter extends CustomPainter {
  const _CouponTicketPainter({required this.accent});

  final Color accent;

  Path _ticketPath(Size size) {
    const r = 5.0;
    const notch = 4.0;
    final midY = size.height / 2;

    return Path()
      ..moveTo(r, 0)
      ..lineTo(size.width - r, 0)
      ..quadraticBezierTo(size.width, 0, size.width, r)
      ..lineTo(size.width, midY - notch)
      ..arcToPoint(
        Offset(size.width, midY + notch),
        radius: const Radius.circular(notch),
        clockwise: false,
      )
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(r, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - r)
      ..lineTo(0, midY + notch)
      ..arcToPoint(
        Offset(0, midY - notch),
        radius: const Radius.circular(notch),
        clockwise: false,
      )
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _ticketPath(size);

    final fillPaint = Paint()
      ..color = accent.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Dashed ticket border
    final borderPaint = Paint()
      ..color = accent.withValues(alpha: 0.45)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (final metric in path.computeMetrics()) {
      double distance = 0;
      const dash = 4.0;
      const gap = 2.5;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), borderPaint);
        distance += dash + gap;
      }
    }

    // Vertical perforation stub line
    const stubX = 28.0;
    if (size.width > stubX + 20) {
      final perfPaint = Paint()
        ..color = accent.withValues(alpha: 0.35)
        ..strokeWidth = 1.0;
      for (double y = 4; y < size.height - 4; y += 5) {
        canvas.drawLine(
          Offset(stubX, y),
          Offset(stubX, (y + 2.5).clamp(4.0, size.height - 4)),
          perfPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CouponTicketPainter oldDelegate) =>
      oldDelegate.accent != accent;
}
