import 'dart:async';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/services/api_client.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';

class QueueScreen extends StatefulWidget {
  const QueueScreen({super.key});

  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen> {
  Timer? _timer;
  Map<String, dynamic>? ticket;
  String? error;

  @override
  void initState() {
    super.initState();
    ticket = context.read<AppState>().activeQueueTicket;
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => _poll());
  }

  Future<void> _poll() async {
    final t = context.read<AppState>().activeQueueTicket;
    if (t == null || t['id'] == null) return;
    try {
      final res =
          await context.read<ApiClient>().dio.get('/appointments/${t['id']}/');
      final data = Map<String, dynamic>.from(res.data as Map);
      if (!mounted) return;
      setState(() {
        ticket = data;
        error = null;
      });
      context.read<AppState>().setActiveQueueTicket(data);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = ApiClient.extractError(e));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final number = ticket?['queue_number']?.toString() ?? '—';
    final ahead = ticket?['people_ahead']?.toString() ?? '—';
    final wait = ticket?['estimated_wait_minutes']?.toString() ?? '—';
    final org = ticket?['organization_name']?.toString() ??
        ticket?['organization']?['name']?.toString() ??
        '';

    return Scaffold(
      appBar: AppBar(title: const Text('Live queue')),
      body: ticket == null
          ? const Center(
              child: Text('No active queue ticket',
                  style: TextStyle(color: AppColors.mutedText)))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(error!, style: const TextStyle(color: AppColors.error)),
                  ),
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [AppColors.darkNavy2, AppColors.darkSurface]
                          : [AppColors.teal, const Color(0xFF0E8A86)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      const Text('Your queue number',
                          style: TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 8),
                      Text(
                        number.startsWith('#') ? number : '#$number',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 48,
                            fontWeight: FontWeight.w800),
                      ),
                      if (org.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(org, style: const TextStyle(color: Colors.white70)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _stat(isDark, LucideIcons.users, ahead, 'Ahead')),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _stat(isDark, LucideIcons.clock, '$wait min', 'Est. wait')),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.border),
                  ),
                  child: Column(
                    children: [
                      const Text('Digital pass',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      QrImageView(
                        data: 'queueless://queue/${ticket?['id'] ?? number}',
                        size: 140,
                        backgroundColor: Colors.white,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                AppButton(
                  label: 'Leave queue',
                  variant: AppButtonVariant.danger,
                  onPressed: () {
                    context.read<AppState>().setActiveQueueTicket(null);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
    );
  }

  Widget _stat(bool isDark, IconData icon, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 20, color: AppColors.mutedText),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: AppColors.mutedText, fontSize: 12)),
        ],
      ),
    );
  }
}
