import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color? color;
  final bool showDot;

  const StatusBadge({
    super.key,
    required this.label,
    this.color,
    this.showDot = false,
  });

  factory StatusBadge.fromStatus(String status) {
    final s = status.toLowerCase();
    Color c;
    bool activeDot = false;

    if (s.contains('confirm') || s.contains('complete') || s == 'open') {
      c = AppColors.success;
    } else if (s.contains('service') ||
        s.contains('progress') ||
        s.contains('queue') ||
        s.contains('checked')) {
      c = AppColors.teal;
      activeDot = true;
    } else if (s.contains('pending') ||
        s.contains('wait') ||
        s.contains('resched')) {
      c = AppColors.warning;
      activeDot = true;
    } else if (s.contains('cancel') ||
        s.contains('fail') ||
        s.contains('reject') ||
        s.contains('no_show')) {
      c = AppColors.error;
    } else {
      c = AppColors.mutedText;
    }

    final formatted = status
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');

    return StatusBadge(
      label: formatted.isEmpty ? status : formatted,
      color: c,
      showDot: activeDot,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = color ?? AppColors.mutedText;
    final textColor = isDark
        ? Color.lerp(base, Colors.white, 0.28) ?? base
        : base;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: base.withValues(alpha: isDark ? 0.16 : 0.11),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: base.withValues(alpha: isDark ? 0.28 : 0.20),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: textColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
