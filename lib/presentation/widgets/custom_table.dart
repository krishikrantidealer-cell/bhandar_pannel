import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_semantic_colors.dart';
import 'shimmer_loading.dart';

class TableColumnDef {
  final String label;
  final double? width;
  final int flex;
  final Alignment alignment;

  const TableColumnDef({
    required this.label,
    this.width,
    this.flex = 1,
    this.alignment = Alignment.centerLeft,
  });
}

enum TableActionType { view, edit, delete, custom }

class TableActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;
  final TableActionType type;

  const TableActionButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
    this.type = TableActionType.custom,
  });

  const TableActionButton.view({
    super.key,
    required this.onTap,
    this.tooltip = 'View Details',
    this.icon = Icons.visibility_outlined,
  })  : color = const Color(0xFF3B82F6),
        type = TableActionType.view;

  const TableActionButton.edit({
    super.key,
    required this.onTap,
    this.tooltip = 'Edit Record',
    this.icon = Icons.edit_outlined,
    this.color,
  }) : type = TableActionType.edit;

  const TableActionButton.delete({
    super.key,
    required this.onTap,
    this.tooltip = 'Delete Record',
    this.icon = Icons.delete_outline_rounded,
  })  : color = const Color(0xFFEF4444),
        type = TableActionType.delete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final effectiveColor = color ??
        switch (type) {
          TableActionType.view => sem.info,
          TableActionType.delete => sem.danger,
          TableActionType.edit || TableActionType.custom =>
            theme.colorScheme.primary,
        };

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          hoverColor: effectiveColor.withValues(alpha: 0.15),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOutCubic,
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: effectiveColor.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: effectiveColor.withValues(alpha: isDark ? 0.35 : 0.22),
                width: 1,
              ),
            ),
            child: Center(
              child: Icon(
                icon,
                size: 14.5,
                color: effectiveColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CustomTable extends StatefulWidget {
  final List<TableColumnDef> columns;
  final List<List<Widget>> rows;
  final bool isLoading;
  final bool isRefreshing;
  final int loadingRowCount;
  final String emptyMessage;
  final double minWidth;
  final bool flush;

  const CustomTable({
    super.key,
    required this.columns,
    required this.rows,
    this.isLoading = false,
    this.isRefreshing = false,
    this.loadingRowCount = 6,
    this.emptyMessage = 'No records found',
    this.minWidth = 700,
    this.flush = false,
  });

  @override
  State<CustomTable> createState() => _CustomTableState();
}

class _CustomTableState extends State<CustomTable> {
  final _horizontalScroll = ScrollController();

  @override
  void dispose() {
    _horizontalScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CustomTable(
      :columns,
      :rows,
      :isLoading,
      :isRefreshing,
      :loadingRowCount,
      :emptyMessage,
      :minWidth
    ) = widget;
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (!isLoading && rows.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: sem.surfaceSubtle,
                shape: BoxShape.circle,
                border: Border.all(color: sem.borderSubtle),
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                size: 24,
                color: sem.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              emptyMessage,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: sem.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Try adjusting your search criteria or clearing active filters.',
              style: TextStyle(fontSize: 12, color: sem.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double effectiveWidth =
            (constraints.maxWidth.isFinite && constraints.maxWidth > minWidth)
                ? constraints.maxWidth
                : minWidth;

        return Scrollbar(
          controller: _horizontalScroll,
          thumbVisibility: effectiveWidth > constraints.maxWidth,
          child: SingleChildScrollView(
            controller: _horizontalScroll,
            primary: false,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: effectiveWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header Row
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 11),
                    decoration: BoxDecoration(
                      color: sem.tableHeaderBg,
                      borderRadius: widget.flush
                          ? BorderRadius.zero
                          : const BorderRadius.vertical(
                              top: Radius.circular(8)),
                      border: Border(
                        bottom: BorderSide(color: sem.tableBorder, width: 1),
                      ),
                    ),
                    child: Row(
                      children: columns.asMap().entries.map((entry) {
                        final colIdx = entry.key;
                        final col = entry.value;
                        final child = Padding(
                          padding: EdgeInsets.only(
                            right: colIdx < columns.length - 1 ? 14 : 0,
                          ),
                          child: Align(
                            alignment: col.alignment,
                            child: Text(
                              col.label.toUpperCase(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.55,
                                color: sem.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        );

                        if (col.width != null) {
                          return SizedBox(width: col.width, child: child);
                        }
                        return Expanded(flex: col.flex, child: child);
                      }).toList(),
                    ),
                  ),

                  // Top Accent Linear Progress Bar if refreshing
                  if (isRefreshing)
                    const TopLinearProgressBar()
                  else
                    const SizedBox.shrink(),

                  // Content / Skeleton Rows
                  if (isLoading)
                    TableSkeletonRows(
                      columns: columns,
                      rowCount: loadingRowCount,
                      isDark: isDark,
                    )
                  else
                    // Table Data Rows
                    ...rows.asMap().entries.map((entry) {
                      final index = entry.key;
                      final cells = entry.value;
                      return _HoverableTableRow(
                        sem: sem,
                        isStriped: index.isOdd,
                        child: Row(
                          children: cells.asMap().entries.map((cellEntry) {
                            final colIdx = cellEntry.key;
                            final cellWidget = cellEntry.value;
                            final colDef = columns[colIdx];

                            final alignedChild = Padding(
                              padding: EdgeInsets.only(
                                right: colIdx < columns.length - 1 ? 14 : 0,
                              ),
                              child: Align(
                                alignment: colDef.alignment,
                                child: cellWidget,
                              ),
                            );

                            if (colDef.width != null) {
                              return SizedBox(
                                  width: colDef.width, child: alignedChild);
                            }
                            return Expanded(
                                flex: colDef.flex, child: alignedChild);
                          }).toList(),
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HoverableTableRow extends StatefulWidget {
  final AppSemanticColors sem;
  final bool isStriped;
  final Widget child;

  const _HoverableTableRow({
    required this.sem,
    required this.isStriped,
    required this.child,
  });

  @override
  State<_HoverableTableRow> createState() => _HoverableTableRowState();
}

class _HoverableTableRowState extends State<_HoverableTableRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.isStriped
        ? widget.sem.surfaceSubtle.withValues(alpha: 0.5)
        : Colors.transparent;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: _hovered ? widget.sem.tableRowHover : baseColor,
          border: Border(
            bottom: BorderSide(color: widget.sem.tableBorder, width: 0.8),
          ),
        ),
        child: widget.child,
      ),
    );
  }
}
