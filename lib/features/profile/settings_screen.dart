import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Appearance',
              style: TextStyle(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          RadioGroup<ThemeMode>(
            groupValue: state.themeMode,
            onChanged: (v) => state.setThemeMode(v!),
            child: Column(
              children: [
                RadioListTile<ThemeMode>(
                  title: const Text('System'),
                  value: ThemeMode.system,
                  activeColor: AppColors.teal,
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Light'),
                  value: ThemeMode.light,
                  activeColor: AppColors.teal,
                ),
                RadioListTile<ThemeMode>(
                  title: const Text('Dark'),
                  value: ThemeMode.dark,
                  activeColor: AppColors.teal,
                ),
              ],
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'Security',
              style: TextStyle(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SwitchListTile(
            secondary: const Icon(LucideIcons.fingerprint),
            title: const Text('Biometric app lock'),
            subtitle: const Text('Require Face ID / fingerprint on open'),
            value: state.biometricEnabled,
            activeThumbColor: AppColors.teal,
            onChanged: (v) async {
              if (v) {
                final auth = LocalAuthentication();
                final can =
                    await auth.canCheckBiometrics ||
                    await auth.isDeviceSupported();
                if (!can) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Biometrics not available on this device',
                        ),
                      ),
                    );
                  }
                  return;
                }
              }
              await state.setBiometric(v);
            },
          ),
        ],
      ),
    );
  }
}
