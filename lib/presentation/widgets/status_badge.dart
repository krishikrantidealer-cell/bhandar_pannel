import 'package:flutter/material.dart';
import '../../core/theme/app_semantic_colors.dart';

enum StatusBadgeTone { custom, success, warning, danger, info, neutral }

class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final IconData? icon;
  final StatusBadgeTone tone;

  const StatusBadge({
    super.key,
    required this.label,
    this.color,
    this.icon,
    this.tone = StatusBadgeTone.custom,
  });

  factory StatusBadge.success(String label, {IconData? icon}) => StatusBadge(
        label: label,
        tone: StatusBadgeTone.success,
        icon: icon ?? Icons.check_circle_outline_rounded,
      );

  factory StatusBadge.warning(String label, {IconData? icon}) => StatusBadge(
        label: label,
        tone: StatusBadgeTone.warning,
        icon: icon ?? Icons.warning_amber_rounded,
      );

  factory StatusBadge.danger(String label, {IconData? icon}) => StatusBadge(
        label: label,
        tone: StatusBadgeTone.danger,
        icon: icon ?? Icons.cancel_outlined,
      );

  factory StatusBadge.info(String label, {IconData? icon}) => StatusBadge(
        label: label,
        tone: StatusBadgeTone.info,
        icon: icon ?? Icons.info_outline_rounded,
      );

  factory StatusBadge.neutral(String label, {IconData? icon}) => StatusBadge(
        label: label,
        tone: StatusBadgeTone.neutral,
        icon: icon,
      );

  @override
  Widget build(BuildContext context) {
    final sem = AppSemanticColors.of(context);
    final resolvedColor = color ??
        switch (tone) {
          StatusBadgeTone.success => sem.success,
          StatusBadgeTone.warning => sem.warning,
          StatusBadgeTone.danger => sem.danger,
          StatusBadgeTone.info => sem.info,
          StatusBadgeTone.neutral => sem.textMuted,
          StatusBadgeTone.custom => Theme.of(context).colorScheme.primary,
        };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: resolvedColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: resolvedColor.withValues(alpha: 0.28),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12.5, color: resolvedColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: resolvedColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
