import 'package:flutter/material.dart';
import 'theme_palettes.dart';

@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  final Color surfaceBase;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color borderSubtle;
  final Color divider;

  // Sidebar tokens
  final Color sidebarBg;
  final Color sidebarBorder;
  final Color sidebarText;
  final Color sidebarMutedText;
  final Color sidebarHoverBg;
  final Color sidebarActiveBg;
  final Color sidebarActiveText;
  final Color sidebarSubmenuBg;
  final Color sidebarBadgeBg;
  final Color sidebarBadgeText;

  // Header tokens
  final Color headerBg;
  final Color headerBorder;

  // Table tokens
  final Color tableHeaderBg;
  final Color tableRowHover;
  final Color tableBorder;

  // Typography tokens
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  // Status tokens
  final Color success;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color danger;
  final Color dangerContainer;
  final Color info;
  final Color infoContainer;

  const AppSemanticColors({
    required this.surfaceBase,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.borderSubtle,
    required this.divider,
    required this.sidebarBg,
    required this.sidebarBorder,
    required this.sidebarText,
    required this.sidebarMutedText,
    required this.sidebarHoverBg,
    required this.sidebarActiveBg,
    required this.sidebarActiveText,
    required this.sidebarSubmenuBg,
    required this.sidebarBadgeBg,
    required this.sidebarBadgeText,
    required this.headerBg,
    required this.headerBorder,
    required this.tableHeaderBg,
    required this.tableRowHover,
    required this.tableBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.danger,
    required this.dangerContainer,
    required this.info,
    required this.infoContainer,
  });

  static AppSemanticColors fromPalette(
    PaletteConfig palette, {
    required bool isDark,
  }) {
    if (isDark) {
      return AppSemanticColors(
        surfaceBase: palette.backgroundDark,
        surfaceElevated: palette.surfaceDark,
        surfaceSubtle: const Color(0xFF111827),
        borderSubtle: const Color(0xFF1F2937),
        divider: const Color(0xFF1F2937),
        sidebarBg: const Color(0xFF161E2E),
        sidebarBorder: const Color(0xFF1F2937),
        sidebarText: const Color(0xFFE2E8F0),
        sidebarMutedText: const Color(0xFF94A3B8),
        sidebarHoverBg: const Color(0xFF1E293B),
        sidebarActiveBg: palette.primary.withValues(alpha: 0.18),
        sidebarActiveText: const Color(0xFF34D399),
        sidebarSubmenuBg: const Color(0xFF111827),
        sidebarBadgeBg: palette.primary.withValues(alpha: 0.16),
        sidebarBadgeText: const Color(0xFF34D399),
        headerBg: const Color(0xFF161E2E),
        headerBorder: const Color(0xFF1F2937),
        tableHeaderBg: const Color(0xFF111827),
        tableRowHover: palette.primary.withValues(alpha: 0.08),
        tableBorder: const Color(0xFF1F2937),
        textPrimary: const Color(0xFFF8FAFC),
        textSecondary: const Color(0xFFCBD5E1),
        textMuted: const Color(0xFF94A3B8),
        success: const Color(0xFF10B981),
        successContainer: const Color(0xFF064E3B),
        warning: const Color(0xFFF59E0B),
        warningContainer: const Color(0xFF451A03),
        danger: const Color(0xFFEF4444),
        dangerContainer: const Color(0xFF450A0A),
        info: const Color(0xFF60A5FA),
        infoContainer: const Color(0xFF172554),
      );
    }

    return AppSemanticColors(
      surfaceBase: palette.backgroundLight,
      surfaceElevated: palette.surfaceLight,
      surfaceSubtle: const Color(0xFFF8FAFC),
      borderSubtle: const Color(0xFFE2E8F0),
      divider: const Color(0xFFE2E8F0),
      sidebarBg: const Color(0xFFFFFFFF),
      sidebarBorder: const Color(0xFFE2E8F0),
      sidebarText: const Color(0xFF1E293B),
      sidebarMutedText: const Color(0xFF64748B),
      sidebarHoverBg: const Color(0xFFF1F5F9),
      sidebarActiveBg: palette.primary.withValues(alpha: 0.10),
      sidebarActiveText: palette.secondary,
      sidebarSubmenuBg: const Color(0xFFF8FAFC),
      sidebarBadgeBg: const Color(0xFFF1F5F9),
      sidebarBadgeText: const Color(0xFF475569),
      headerBg: const Color(0xFFFFFFFF),
      headerBorder: const Color(0xFFE2E8F0),
      tableHeaderBg: const Color(0xFFF8FAFC),
      tableRowHover: palette.primary.withValues(alpha: 0.04),
      tableBorder: const Color(0xFFE2E8F0),
      textPrimary: const Color(0xFF0F172A),
      textSecondary: const Color(0xFF334155),
      textMuted: const Color(0xFF64748B),
      success: const Color(0xFF059669),
      successContainer: const Color(0xFFECFDF5),
      warning: const Color(0xFFD97706),
      warningContainer: const Color(0xFFFFFBEB),
      danger: const Color(0xFFDC2626),
      dangerContainer: const Color(0xFFFEF2F2),
      info: const Color(0xFF2563EB),
      infoContainer: const Color(0xFFEFF6FF),
    );
  }

  static final light = fromPalette(AppPalettes.agriEmerald, isDark: false);
  static final dark = fromPalette(AppPalettes.agriEmerald, isDark: true);

  static AppSemanticColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppSemanticColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  AppSemanticColors copyWith({
    Color? surfaceBase,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? borderSubtle,
    Color? divider,
    Color? sidebarBg,
    Color? sidebarBorder,
    Color? sidebarText,
    Color? sidebarMutedText,
    Color? sidebarHoverBg,
    Color? sidebarActiveBg,
    Color? sidebarActiveText,
    Color? sidebarSubmenuBg,
    Color? sidebarBadgeBg,
    Color? sidebarBadgeText,
    Color? headerBg,
    Color? headerBorder,
    Color? tableHeaderBg,
    Color? tableRowHover,
    Color? tableBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? danger,
    Color? dangerContainer,
    Color? info,
    Color? infoContainer,
  }) {
    return AppSemanticColors(
      surfaceBase: surfaceBase ?? this.surfaceBase,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      divider: divider ?? this.divider,
      sidebarBg: sidebarBg ?? this.sidebarBg,
      sidebarBorder: sidebarBorder ?? this.sidebarBorder,
      sidebarText: sidebarText ?? this.sidebarText,
      sidebarMutedText: sidebarMutedText ?? this.sidebarMutedText,
      sidebarHoverBg: sidebarHoverBg ?? this.sidebarHoverBg,
      sidebarActiveBg: sidebarActiveBg ?? this.sidebarActiveBg,
      sidebarActiveText: sidebarActiveText ?? this.sidebarActiveText,
      sidebarSubmenuBg: sidebarSubmenuBg ?? this.sidebarSubmenuBg,
      sidebarBadgeBg: sidebarBadgeBg ?? this.sidebarBadgeBg,
      sidebarBadgeText: sidebarBadgeText ?? this.sidebarBadgeText,
      headerBg: headerBg ?? this.headerBg,
      headerBorder: headerBorder ?? this.headerBorder,
      tableHeaderBg: tableHeaderBg ?? this.tableHeaderBg,
      tableRowHover: tableRowHover ?? this.tableRowHover,
      tableBorder: tableBorder ?? this.tableBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      danger: danger ?? this.danger,
      dangerContainer: dangerContainer ?? this.dangerContainer,
      info: info ?? this.info,
      infoContainer: infoContainer ?? this.infoContainer,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      surfaceBase: Color.lerp(surfaceBase, other.surfaceBase, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      sidebarBg: Color.lerp(sidebarBg, other.sidebarBg, t)!,
      sidebarBorder: Color.lerp(sidebarBorder, other.sidebarBorder, t)!,
      sidebarText: Color.lerp(sidebarText, other.sidebarText, t)!,
      sidebarMutedText:
          Color.lerp(sidebarMutedText, other.sidebarMutedText, t)!,
      sidebarHoverBg: Color.lerp(sidebarHoverBg, other.sidebarHoverBg, t)!,
      sidebarActiveBg: Color.lerp(sidebarActiveBg, other.sidebarActiveBg, t)!,
      sidebarActiveText:
          Color.lerp(sidebarActiveText, other.sidebarActiveText, t)!,
      sidebarSubmenuBg:
          Color.lerp(sidebarSubmenuBg, other.sidebarSubmenuBg, t)!,
      sidebarBadgeBg: Color.lerp(sidebarBadgeBg, other.sidebarBadgeBg, t)!,
      sidebarBadgeText:
          Color.lerp(sidebarBadgeText, other.sidebarBadgeText, t)!,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      headerBorder: Color.lerp(headerBorder, other.headerBorder, t)!,
      tableHeaderBg: Color.lerp(tableHeaderBg, other.tableHeaderBg, t)!,
      tableRowHover: Color.lerp(tableRowHover, other.tableRowHover, t)!,
      tableBorder: Color.lerp(tableBorder, other.tableBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerContainer: Color.lerp(dangerContainer, other.dangerContainer, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoContainer: Color.lerp(infoContainer, other.infoContainer, t)!,
    );
  }
}
