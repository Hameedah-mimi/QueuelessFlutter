import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'APPEARANCE',
              style: TextStyle(
                color: muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _ThemeOptionCard(
                  icon: Icons.brightness_auto_outlined,
                  label: 'System',
                  selected: state.themeMode == ThemeMode.system,
                  accent: accent,
                  surface: surface,
                  border: border,
                  muted: muted,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    state.setThemeMode(ThemeMode.system);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ThemeOptionCard(
                  icon: Icons.light_mode_outlined,
                  label: 'Light',
                  selected: state.themeMode == ThemeMode.light,
                  accent: accent,
                  surface: surface,
                  border: border,
                  muted: muted,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    state.setThemeMode(ThemeMode.light);
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ThemeOptionCard(
                  icon: Icons.dark_mode_outlined,
                  label: 'Dark',
                  selected: state.themeMode == ThemeMode.dark,
                  accent: accent,
                  surface: surface,
                  border: border,
                  muted: muted,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    state.setThemeMode(ThemeMode.dark);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              'SECURITY',
              style: TextStyle(
                color: muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            child: SwitchListTile.adaptive(
              secondary: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(LucideIcons.fingerprint, size: 19, color: accent),
              ),
              title: const Text(
                'Biometric app lock',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
              ),
              subtitle: Text(
                'Require Face ID or fingerprint on open',
                style: TextStyle(color: muted, fontSize: 12.5),
              ),
              value: state.biometricEnabled,
              activeTrackColor: accent,
              onChanged: (v) async {
                final messenger = ScaffoldMessenger.of(context);
                HapticFeedback.selectionClick();
                if (v) {
                  final auth = LocalAuthentication();
                  final can =
                      await auth.canCheckBiometrics ||
                      await auth.isDeviceSupported();
                  if (!can) {
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Biometrics not available on this device',
                        ),
                      ),
                    );
                    return;
                  }
                }
                await state.setBiometric(v);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color accent;
  final Color surface;
  final Color border;
  final Color muted;
  final VoidCallback onTap;

  const _ThemeOptionCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.accent,
    required this.surface,
    required this.border,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: isDark ? 0.14 : 0.10)
              : surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? accent : border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22, color: selected ? accent : muted),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? accent : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
