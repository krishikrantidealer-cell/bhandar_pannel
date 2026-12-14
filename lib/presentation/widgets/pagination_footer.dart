import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_semantic_colors.dart';

class PaginationFooter extends StatelessWidget {
  final int totalItems;
  final int totalPages;
  final int currentPage;
  final int rowsPerPage;
  final List<int> rowsPerPageOptions;
  final int startIndex;
  final int endIndex;
  final bool isWide;
  final bool isLoading;
  final String itemLabel;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onRowsPerPageChanged;

  const PaginationFooter({
    super.key,
    required this.totalItems,
    required this.totalPages,
    required this.currentPage,
    required this.rowsPerPage,
    this.rowsPerPageOptions = const [10, 25, 50, 100],
    required this.startIndex,
    required this.endIndex,
    required this.isWide,
    this.isLoading = false,
    this.itemLabel = 'products',
    required this.onPageChanged,
    required this.onRowsPerPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final sem = AppSemanticColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final startDisplay = totalItems == 0 ? 0 : startIndex + 1;
    final safeRows = rowsPerPageOptions.contains(rowsPerPage)
        ? rowsPerPage
        : rowsPerPageOptions.first;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wideLayout = isWide &&
            (!constraints.maxWidth.isFinite || constraints.maxWidth >= 760);
        return Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
              horizontal: wideLayout ? 16 : 12, vertical: 10),
          decoration: BoxDecoration(
            color: sem.surfaceSubtle,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(12),
              bottomRight: Radius.circular(12),
            ),
            border: Border(
              top: BorderSide(color: sem.borderSubtle, width: 1),
            ),
          ),
          child: wideLayout
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      totalItems == 0
                          ? 'No $itemLabel found'
                          : 'Showing $startDisplay–$endIndex of $totalItems $itemLabel',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: sem.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      'Rows per page:',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: sem.textMuted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildRowsDropdown(sem, safeRows),
                  ],
                ),
                _buildPaginationControls(sem, primary),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Text(
                      totalItems == 0
                          ? '0 $itemLabel'
                          : '$startDisplay–$endIndex of $totalItems',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: sem.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Rows:',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: sem.textMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _buildRowsDropdown(sem, safeRows),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Center(child: _buildPaginationControls(sem, primary)),
              ],
            ),
        );
      },
    );
  }

  Widget _buildRowsDropdown(AppSemanticColors sem, int safeRows) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: sem.surfaceElevated,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: sem.borderSubtle),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: safeRows,
          isDense: true,
          dropdownColor: sem.surfaceElevated,
          icon: Icon(Icons.arrow_drop_down_rounded,
              size: 18, color: sem.textSecondary),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: sem.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          items: rowsPerPageOptions
              .map((n) => DropdownMenuItem<int>(value: n, child: Text('$n')))
              .toList(),
          onChanged: isLoading
              ? null
              : (val) {
                  if (val != null) onRowsPerPageChanged(val);
                },
        ),
      ),
    );
  }

  Widget _buildPaginationControls(AppSemanticColors sem, Color primary) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: [
        _buildPageNavButton(
          sem: sem,
          icon: Icons.first_page_rounded,
          tooltip: 'First Page',
          enabled: !isLoading && currentPage > 1,
          onTap: () => onPageChanged(1),
        ),
        const SizedBox(width: 4),
        _buildPageNavButton(
          sem: sem,
          icon: Icons.chevron_left_rounded,
          tooltip: 'Previous Page',
          enabled: !isLoading && currentPage > 1,
          onTap: () => onPageChanged(currentPage - 1),
        ),
        const SizedBox(width: 6),
        ...List.generate(totalPages, (index) {
          final pageNum = index + 1;
          if (totalPages > 5) {
            if (pageNum != 1 &&
                pageNum != totalPages &&
                (pageNum < currentPage - 1 || pageNum > currentPage + 1)) {
              if (pageNum == currentPage - 2 || pageNum == currentPage + 2) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(
                    '…',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: sem.textMuted,
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            }
          }

          final isActive = pageNum == currentPage;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: (!isLoading && !isActive)
                  ? () => onPageChanged(pageNum)
                  : null,
              child: Container(
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: isActive ? primary : sem.surfaceElevated,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isActive ? primary : sem.borderSubtle,
                  ),
                ),
                child: Center(
                  child: Text(
                    '$pageNum',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                      color: isActive ? Colors.white : sem.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(width: 6),
        _buildPageNavButton(
          sem: sem,
          icon: Icons.chevron_right_rounded,
          tooltip: 'Next Page',
          enabled: !isLoading && currentPage < totalPages,
          onTap: () => onPageChanged(currentPage + 1),
        ),
        const SizedBox(width: 4),
        _buildPageNavButton(
          sem: sem,
          icon: Icons.last_page_rounded,
          tooltip: 'Last Page',
          enabled: !isLoading && currentPage < totalPages,
          onTap: () => onPageChanged(totalPages),
        ),
      ],
    );
  }

  Widget _buildPageNavButton({
    required AppSemanticColors sem,
    required IconData icon,
    required String tooltip,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: enabled ? onTap : null,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: sem.borderSubtle),
            color: enabled
                ? sem.surfaceElevated
                : sem.surfaceSubtle.withValues(alpha: 0.6),
          ),
          child: Center(
            child: Icon(
              icon,
              size: 16,
              color: enabled ? sem.textPrimary : sem.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
