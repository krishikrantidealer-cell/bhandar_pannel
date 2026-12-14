import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/utils/formatters.dart';
import '../../../models/dashboard_stats.dart';
import 'dashboard_components.dart';

class DashboardTrendChart extends StatefulWidget {
  final DashboardStats stats;
  final Map<String, String> filters;
  final ValueChanged<String> onPeriodChanged;
  final ValueChanged<int> onMonthSelected;
  final VoidCallback onCustomRange;

  const DashboardTrendChart({
    super.key,
    required this.stats,
    required this.filters,
    required this.onPeriodChanged,
    required this.onMonthSelected,
    required this.onCustomRange,
  });

  @override
  State<DashboardTrendChart> createState() => _DashboardTrendChartState();
}

class _DashboardTrendChartState extends State<DashboardTrendChart> {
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

  bool _orders = false;

  int? _activeMonth(DateTime nowIst) {
    if (widget.filters['period'] != 'custom') return null;
    final fromStr = widget.filters['from'];
    final toStr = widget.filters['to'];
    if (fromStr == null || toStr == null) return null;
    final from = DateTime.tryParse(fromStr);
    final to = DateTime.tryParse(toStr);
    if (from == null || to == null) return null;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final nowIst =
        DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    final activePeriod = widget.filters['period'] ?? '7d';
    final selectedMonth = _activeMonth(nowIst);
    final isCustomNonMonth = activePeriod == 'custom' && selectedMonth == null;

    final trend = widget.stats.revenueTrend;
    final values =
        trend.map((p) => _orders ? p.orders.toDouble() : p.amount).toList();
    final total = values.fold<double>(0, (sum, v) => sum + v);
    final peak = values.fold<double>(0, math.max);
    final avg = values.isEmpty ? 0.0 : total / values.length;
    final ceiling = _orders
        ? math.max(4.0, (peak * 1.25 / 4).ceil() * 4.0)
        : math.max(1.0, peak * 1.2);
    final interval = math.max(1.0, ((trend.length - 1) / 5).ceilToDouble());

    final accent =
        _orders ? const Color(0xFF3B82F6) : const Color(0xFF22C55E);

    return DashboardPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, c) {
              final compact = c.maxWidth < 720;
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Revenue & order trends',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Revenue excludes COD.',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );

              final metricToggle = Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: isDark ? .06 : .05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: .15),
                  ),
                ),
                child: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    _SegmentButton(
                      label: 'Net online revenue',
                      selected: !_orders,
                      color: const Color(0xFF22C55E),
                      onTap: () => setState(() => _orders = false),
                    ),
                    _SegmentButton(
                      label: 'Order volume',
                      selected: _orders,
                      color: const Color(0xFF3B82F6),
                      onTap: () => setState(() => _orders = true),
                    ),
                  ],
                ),
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    const SizedBox(height: 12),
                    metricToggle,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: 12),
                  metricToggle,
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          // Period presets + custom date range + summary stats
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FilterPill(
                label: 'Weekly (7d)',
                selected: activePeriod == '7d',
                onTap: () => widget.onPeriodChanged('7d'),
              ),
              _FilterPill(
                label: 'Last 30d',
                selected: activePeriod == '30d',
                onTap: () => widget.onPeriodChanged('30d'),
              ),
              _FilterPill(
                label: isCustomNonMonth && widget.stats.periodFrom.isNotEmpty
                    ? '${widget.stats.periodFrom} – ${widget.stats.periodTo}'
                    : 'Custom dates',
                icon: Icons.date_range_outlined,
                selected: isCustomNonMonth,
                onTap: widget.onCustomRange,
              ),
              if (activePeriod == 'custom')
                TextButton.icon(
                  onPressed: () => widget.onPeriodChanged('7d'),
                  icon: const Icon(Icons.restart_alt_rounded, size: 15),
                  label: const Text('Reset'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          // 12-Month selector (upcoming months disabled)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(12, (index) {
              final month = index + 1;
              final isUpcoming = month > nowIst.month;
              final isSelected = selectedMonth == month;
              return _MonthPill(
                label: _months[index],
                selected: isSelected,
                disabled: isUpcoming,
                onTap: isUpcoming ? null : () => widget.onMonthSelected(month),
              );
            }),
          ),
          const SizedBox(height: 14),
          // Compact summary metrics strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? .07 : .04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accent.withValues(alpha: .16)),
            ),
            child: Wrap(
              spacing: 24,
              runSpacing: 8,
              children: [
                _MiniStat(
                  label: _orders ? 'Period orders' : 'Period revenue',
                  value: _orders
                      ? AppFormatters.formatNumber(total.round())
                      : AppFormatters.formatCurrency(total),
                  color: accent,
                ),
                _MiniStat(
                  label: 'Daily avg',
                  value: _orders
                      ? avg.toStringAsFixed(1)
                      : AppFormatters.formatCurrency(avg),
                  color: scheme.onSurface,
                ),
                _MiniStat(
                  label: 'Peak day',
                  value: _orders
                      ? AppFormatters.formatNumber(peak.round())
                      : AppFormatters.formatCurrency(peak),
                  color: scheme.onSurface,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 225,
            child: trend.isEmpty
                ? const Center(child: Text('No trend data available.'))
                : Semantics(
                    label: _orders
                        ? 'Daily order counts'
                        : 'Daily retained online revenue',
                    child: RepaintBoundary(
                      child: LineChart(
                        LineChartData(
                          minX: 0,
                          maxX: math.max(1, trend.length - 1).toDouble(),
                          minY: 0,
                          maxY: ceiling,
                          gridData: FlGridData(
                            drawVerticalLine: false,
                            horizontalInterval: ceiling / 4,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: theme.dividerColor.withValues(alpha: .16),
                              strokeWidth: 1,
                              dashArray: const [4, 5],
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 62,
                                interval: ceiling / 4,
                                getTitlesWidget: (v, _) => Text(
                                  _orders
                                      ? v.toInt().toString()
                                      : AppFormatters.formatCompactCurrency(v),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: interval,
                                getTitlesWidget: (v, _) {
                                  final i = v.toInt();
                                  if (v != i || i < 0 || i >= trend.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      trend[i].label,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            handleBuiltInTouches: true,
                            getTouchedSpotIndicator: (barData, spotIndexes) =>
                                spotIndexes
                                    .map(
                                      (_) => TouchedSpotIndicatorData(
                                        FlLine(
                                          color: accent.withValues(alpha: .35),
                                          strokeWidth: 1.5,
                                          dashArray: const [3, 3],
                                        ),
                                        FlDotData(
                                          show: true,
                                          getDotPainter: (_, __, ___, ____) =>
                                              FlDotCirclePainter(
                                            radius: 5.5,
                                            color: scheme.surface,
                                            strokeWidth: 2.5,
                                            strokeColor: accent,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipColor: (_) => isDark
                                  ? const Color(0xFF141A17)
                                  : const Color(0xFF0F172A),
                              tooltipBorder: BorderSide(
                                color: accent.withValues(alpha: .45),
                              ),
                              tooltipBorderRadius: BorderRadius.circular(10),
                              fitInsideHorizontally: true,
                              fitInsideVertically: true,
                              getTooltipItems: (spots) => spots.map((spot) {
                                final p = trend[spot.x.toInt()];
                                return LineTooltipItem(
                                  '${p.date}\n${_orders ? '${p.orders} orders' : AppFormatters.formatCurrency(p.amount)}',
                                  const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          lineBarsData: [
                            LineChartBarData(
                              spots: List.generate(
                                values.length,
                                (i) => FlSpot(i.toDouble(), values[i]),
                              ),
                              color: accent,
                              barWidth: 3,
                              isCurved: true,
                              preventCurveOverShooting: true,
                              isStrokeCapRound: true,
                              dotData: FlDotData(
                                show: values.length <= 14,
                                getDotPainter: (_, __, ___, ____) =>
                                    FlDotCirclePainter(
                                  radius: 3.5,
                                  color: scheme.surface,
                                  strokeWidth: 2,
                                  strokeColor: accent,
                                ),
                              ),
                              belowBarData: BarAreaData(
                                show: true,
                                gradient: LinearGradient(
                                  colors: [
                                    accent.withValues(alpha: .26),
                                    accent.withValues(alpha: .01),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                        ),
                        duration: const Duration(milliseconds: 280),
                        curve: Curves.easeInOutCubic,
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 16),
          _AllTimeOrderSummaryStrip(stats: widget.stats),
        ],
      ),
    );
  }
}

class _AllTimeOrderSummaryStrip extends StatelessWidget {
  final DashboardStats stats;
  const _AllTimeOrderSummaryStrip({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      _AllTimeTileData(
        label: 'Total Orders',
        value: AppFormatters.formatNumber(stats.allTimeTotalOrders),
        subtitle: 'Till now',
        icon: Icons.shopping_bag_outlined,
        color: const Color(0xFF3B82F6),
      ),
      _AllTimeTileData(
        label: 'Completed',
        value: AppFormatters.formatNumber(stats.allTimeCompletedOrders),
        subtitle: 'Delivered & completed',
        icon: Icons.check_circle_outline_rounded,
        color: const Color(0xFF22C55E),
      ),
      _AllTimeTileData(
        label: 'Processing',
        value: AppFormatters.formatNumber(stats.allTimeProcessingOrders),
        subtitle: 'In progress',
        icon: Icons.autorenew_rounded,
        color: const Color(0xFFF59E0B),
      ),
      _AllTimeTileData(
        label: 'Total Revenue',
        value: AppFormatters.formatCurrency(stats.allTimeTotalRevenue),
        subtitle: 'Till date',
        icon: Icons.currency_rupee_rounded,
        color: const Color(0xFF10B981),
      ),
    ];

    return LayoutBuilder(builder: (context, c) {
      final columns = c.maxWidth >= 640 ? 4 : 2;
      const spacing = 10.0;
      final rows = <Widget>[];
      for (var i = 0; i < items.length; i += columns) {
        final slice = items.skip(i).take(columns).toList();
        if (rows.isNotEmpty) rows.add(const SizedBox(height: spacing));
        rows.add(IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(columns, (j) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: j == 0 ? 0 : spacing),
                  child: _AllTimeTile(data: slice[j]),
                ),
              );
            }),
          ),
        ));
      }
      return Column(children: rows);
    });
  }
}

class _AllTimeTileData {
  final String label, value, subtitle;
  final IconData icon;
  final Color color;
  const _AllTimeTileData({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

class _AllTimeTile extends StatelessWidget {
  final _AllTimeTileData data;
  const _AllTimeTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final fg = isDark ? Color.lerp(data.color, Colors.white, .3)! : data.color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              data.color.withValues(alpha: isDark ? .10 : .05),
              scheme.surface,
            ),
            scheme.surface,
          ],
        ),
        border: Border.all(color: data.color.withValues(alpha: .22)),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: isDark ? .18 : .11),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: data.color.withValues(alpha: .25)),
            ),
            child: Icon(data.icon, color: fg, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    data.value,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  data.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant.withValues(alpha: .8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<DateTimeRange?> showDashboardDateRangeDialog(
  BuildContext context, {
  DateTimeRange? initialRange,
}) {
  return showDialog<DateTimeRange>(
    context: context,
    builder: (_) => _CustomDateRangeDialog(initialRange: initialRange),
  );
}

class _CustomDateRangeDialog extends StatefulWidget {
  final DateTimeRange? initialRange;
  const _CustomDateRangeDialog({this.initialRange});

  @override
  State<_CustomDateRangeDialog> createState() => _CustomDateRangeDialogState();
}

class _CustomDateRangeDialogState extends State<_CustomDateRangeDialog> {
  static const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static final _isoFormat = DateFormat('yyyy-MM-dd');

  late final DateTime _today;
  late DateTime _viewMonth;
  late final TextEditingController _startCtrl;
  late final TextEditingController _endCtrl;
  DateTime? _start;
  DateTime? _end;
  bool _editingEnd = false;
  String? _inputError;

  @override
  void initState() {
    super.initState();
    final now =
        DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    _today = DateTime.utc(now.year, now.month, now.day);
    final initEnd = widget.initialRange?.end;
    final initStart = widget.initialRange?.start;
    if (initStart != null && initEnd != null) {
      _start = DateTime.utc(initStart.year, initStart.month, initStart.day);
      _end = DateTime.utc(initEnd.year, initEnd.month, initEnd.day);
      if (_end!.isAfter(_today)) _end = _today;
      if (_start!.isAfter(_end!)) _start = _end;
      _viewMonth = DateTime.utc(_end!.year, _end!.month, 1);
    } else {
      _end = _today;
      _start = _today.subtract(const Duration(days: 6));
      _viewMonth = DateTime.utc(_today.year, _today.month, 1);
    }
    _startCtrl = TextEditingController(
        text: _start == null ? '' : _isoFormat.format(_start!));
    _endCtrl = TextEditingController(
        text: _end == null ? '' : _isoFormat.format(_end!));
  }

  @override
  void dispose() {
    _startCtrl.dispose();
    _endCtrl.dispose();
    super.dispose();
  }

  DateTime? _parseDate(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    final isoMatch = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (isoMatch != null) {
      final y = int.parse(isoMatch.group(1)!);
      final m = int.parse(isoMatch.group(2)!);
      final d = int.parse(isoMatch.group(3)!);
      final parsed = DateTime.utc(y, m, d);
      if (parsed.year == y && parsed.month == m && parsed.day == d) {
        return parsed;
      }
      return null;
    }
    final dmyMatch =
        RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(text);
    if (dmyMatch != null) {
      final d = int.parse(dmyMatch.group(1)!);
      final m = int.parse(dmyMatch.group(2)!);
      final y = int.parse(dmyMatch.group(3)!);
      final parsed = DateTime.utc(y, m, d);
      if (parsed.year == y && parsed.month == m && parsed.day == d) {
        return parsed;
      }
    }
    return null;
  }

  void _onDateTyped(String raw, {required bool isEnd}) {
    final parsed = _parseDate(raw);
    setState(() {
      _editingEnd = isEnd;
      if (parsed == null) {
        _inputError = 'Use YYYY-MM-DD or DD/MM/YYYY';
        return;
      }
      if (parsed.isAfter(_today)) {
        _inputError = 'Date cannot be in the future';
        return;
      }
      _inputError = null;
      if (isEnd) {
        _end = parsed;
        if (_start != null && _start!.isAfter(_end!)) {
          _start = _end;
          _startCtrl.text = _isoFormat.format(_start!);
        }
      } else {
        _start = parsed;
        if (_end != null && _end!.isBefore(_start!)) {
          _end = _start;
          _endCtrl.text = _isoFormat.format(_end!);
        }
      }
      _viewMonth = DateTime.utc(parsed.year, parsed.month, 1);
    });
  }

  void _selectDay(DateTime day) {
    if (day.isAfter(_today)) return;
    setState(() {
      _inputError = null;
      if (!_editingEnd) {
        _start = day;
        _startCtrl.text = _isoFormat.format(day);
        if (_end != null && _end!.isBefore(day)) {
          _end = null;
          _endCtrl.clear();
        }
        _editingEnd = true;
      } else {
        if (_start != null && day.isBefore(_start!)) {
          _end = _start;
          _start = day;
          _startCtrl.text = _isoFormat.format(_start!);
          _endCtrl.text = _isoFormat.format(_end!);
        } else {
          _start ??= day;
          _end = day;
          _startCtrl.text = _isoFormat.format(_start!);
          _endCtrl.text = _isoFormat.format(_end!);
        }
        _editingEnd = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final effectiveEnd = _end ?? _start;
    final dayCount = (_start != null && effectiveEnd != null)
        ? effectiveEnd.difference(_start!).inDays + 1
        : 0;
    final tooLong = dayCount > 366;
    final canApply = _start != null && effectiveEnd != null && !tooLong;

    final firstOfMonth = DateTime.utc(_viewMonth.year, _viewMonth.month, 1);
    final daysInMonth =
        DateTime.utc(_viewMonth.year, _viewMonth.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday % 7;
    final totalCells = leadingBlanks + daysInMonth;
    final rowCount = (totalCells / 7).ceil();
    final canGoNext = _viewMonth.year < _today.year ||
        (_viewMonth.year == _today.year && _viewMonth.month < _today.month);

    return Dialog(
      backgroundColor: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: .18)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.date_range_rounded,
                        size: 18, color: scheme.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Custom date range',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Select up to 366 days (IST)',
                          style: TextStyle(
                              fontSize: 11.5, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Editable start / end date fields
              Row(
                children: [
                  Expanded(
                    child: _EditableDateField(
                      label: 'Start date',
                      controller: _startCtrl,
                      active: !_editingEnd,
                      onTap: () => setState(() => _editingEnd = false),
                      onChanged: (v) => _onDateTyped(v, isEnd: false),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.arrow_forward_rounded,
                        size: 16, color: scheme.onSurfaceVariant),
                  ),
                  Expanded(
                    child: _EditableDateField(
                      label: 'End date',
                      controller: _endCtrl,
                      active: _editingEnd,
                      onTap: () => setState(() => _editingEnd = true),
                      onChanged: (v) => _onDateTyped(v, isEnd: true),
                    ),
                  ),
                  if (dayCount > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: (tooLong ? scheme.error : scheme.primary)
                            .withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$dayCount d',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: tooLong ? scheme.error : scheme.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (_inputError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _inputError!,
                    style: TextStyle(fontSize: 11.5, color: scheme.error),
                  ),
                ),
              const SizedBox(height: 12),
              // Month navigation
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => setState(() {
                      _viewMonth = DateTime.utc(
                          _viewMonth.year, _viewMonth.month - 1, 1);
                    }),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        DateFormat('MMMM yyyy').format(_viewMonth),
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: canGoNext
                        ? () => setState(() {
                              _viewMonth = DateTime.utc(
                                  _viewMonth.year, _viewMonth.month + 1, 1);
                            })
                        : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: _weekdays
                    .map((d) => Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 6),
              // Calendar grid
              ...List.generate(rowCount, (r) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: List.generate(7, (c) {
                      final idx = r * 7 + c;
                      final dayNum = idx - leadingBlanks + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) {
                        return const Expanded(child: SizedBox(height: 34));
                      }
                      final day = DateTime.utc(
                          _viewMonth.year, _viewMonth.month, dayNum);
                      final isFuture = day.isAfter(_today);
                      final isStart = _start != null && day == _start;
                      final isEnd = effectiveEnd != null && day == effectiveEnd;
                      final inRange = _start != null &&
                          effectiveEnd != null &&
                          !day.isBefore(_start!) &&
                          !day.isAfter(effectiveEnd);

                      return Expanded(
                        child: InkWell(
                          onTap: isFuture ? null : () => _selectDay(day),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            height: 34,
                            decoration: BoxDecoration(
                              color: isStart || isEnd
                                  ? scheme.primary
                                  : inRange
                                      ? scheme.primary.withValues(alpha: .16)
                                      : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                              border: day == _today && !isStart && !isEnd
                                  ? Border.all(
                                      color:
                                          scheme.primary.withValues(alpha: .5))
                                  : null,
                            ),
                            child: Center(
                              child: Text(
                                '$dayNum',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: isStart || isEnd
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isStart || isEnd
                                      ? Colors.white
                                      : isFuture
                                          ? scheme.onSurfaceVariant
                                              .withValues(alpha: .35)
                                          : scheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
              if (tooLong)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Please select up to 366 days.',
                    style: TextStyle(fontSize: 12, color: scheme.error),
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: canApply
                        ? () => Navigator.of(context).pop(
                              DateTimeRange(start: _start!, end: effectiveEnd),
                            )
                        : null,
                    child: const Text('Apply range'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditableDateField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool active;
  final VoidCallback onTap;
  final ValueChanged<String> onChanged;

  const _EditableDateField({
    required this.label,
    required this.controller,
    required this.active,
    required this.onTap,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: isDark ? .05 : .04),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active
                ? scheme.primary.withValues(alpha: .75)
                : theme.dividerColor.withValues(alpha: .18),
            width: active ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: active ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            TextField(
              controller: controller,
              onTap: onTap,
              onChanged: onChanged,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                hintText: 'YYYY-MM-DD',
                hintStyle: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant.withValues(alpha: .5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: .16) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? color.withValues(alpha: .5) : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: .15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? scheme.primary.withValues(alpha: .55)
                : Theme.of(context).dividerColor.withValues(alpha: .22),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthPill extends StatelessWidget {
  final String label;
  final bool selected;
  final bool disabled;
  final VoidCallback? onTap;

  const _MonthPill({
    required this.label,
    required this.selected,
    required this.disabled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final pill = InkWell(
      onTap: disabled ? null : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: .18)
              : disabled
                  ? scheme.onSurface.withValues(alpha: .02)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? scheme.primary.withValues(alpha: .6)
                : Theme.of(context)
                    .dividerColor
                    .withValues(alpha: disabled ? .08 : .2),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: disabled
                ? scheme.onSurfaceVariant.withValues(alpha: .35)
                : selected
                    ? scheme.onSurface
                    : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    return disabled
        ? Tooltip(message: 'Upcoming month', child: pill)
        : pill;
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          TextSpan(
            text: value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
