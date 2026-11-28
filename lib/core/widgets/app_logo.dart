import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;

  const AppLogo({super.key, this.size = 36, this.showWordmark = true});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _IconMark(size: size),
        if (showWordmark) ...[
          const SizedBox(width: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Queue',
                  style: TextStyle(
                    fontSize: size * 0.55,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.lightText : AppColors.navy,
                  ),
                ),
                TextSpan(
                  text: 'Less',
                  style: TextStyle(
                    fontSize: size * 0.55,
                    fontWeight: FontWeight.w800,
                    color: isDark ? AppColors.tealBright : AppColors.teal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _IconMark extends StatelessWidget {
  final double size;
  const _IconMark({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          'assets/images/queless.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.navy, width: size * 0.08),
            ),
            child: Center(
              child: Transform.rotate(
                angle: 0.785,
                child: Container(
                  width: size * 0.32,
                  height: size * 0.32,
                  decoration: BoxDecoration(
                    color: AppColors.teal,
                    borderRadius: BorderRadius.circular(size * 0.06),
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
