import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/services/api_client.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';

class QueueScreen extends StatefulWidget {
  const QueueScreen({super.key});

  @override
  State<QueueScreen> createState() => _QueueScreenState();
}

class _QueueScreenState extends State<QueueScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _pulse;
  Map<String, dynamic>? ticket;
  String? error;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    ticket = context.read<AppState>().activeQueueTicket;
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => _poll());
  }

  Future<void> _poll() async {
    final t = context.read<AppState>().activeQueueTicket;
    if (t == null || t['id'] == null) return;
    try {
      final res = await context.read<ApiClient>().dio.get(
        '/appointments/${t['id']}/',
      );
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

  Future<void> _leaveQueue() async {
    final t = ticket;
    if (t == null) return;
    setState(() => _leaving = true);
    try {
      if (t['id'] != null) {
        await context.read<ApiClient>().dio.post(
          '/appointments/${t['id']}/cancel/',
          data: {'reason': 'Left virtual queue'},
        );
      }
    } catch (_) {
      // Clear local active ticket even if already closed
    }
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    context.read<AppState>().setActiveQueueTicket(null);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    final number = ticket?['queue_number']?.toString() ?? '—';
    final ahead = ticket?['people_ahead']?.toString() ?? '—';
    final wait = ticket?['estimated_wait_minutes']?.toString() ?? '—';
    final org =
        ticket?['organization_name']?.toString() ??
        ticket?['organization']?['name']?.toString() ??
        '';
    final svc =
        ticket?['service_name']?.toString() ??
        ticket?['service']?['name']?.toString() ??
        '';

    return Scaffold(
      appBar: AppBar(title: const Text('Live Queue Pass')),
      body: ticket == null
          ? EmptyState(
              icon: LucideIcons.clock,
              title: 'No active queue ticket',
              subtitle:
                  'Book a service or join a virtual queue at any business to receive a live pass.',
              actionLabel: 'Explore Businesses',
              onAction: () => context.go('/explore'),
            )
          : RefreshIndicator(
              onRefresh: _poll,
              color: accent,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          error!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  // Digital Boarding-Pass Card
                  Container(
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isDark
                                  ? [
                                      AppColors.darkNavy2,
                                      AppColors.darkElevated,
                                    ]
                                  : [AppColors.navy, const Color(0xFF16435E)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                          child: Column(
                            children: [
                              FadeTransition(
                                opacity: Tween(
                                  begin: 0.55,
                                  end: 1.0,
                                ).animate(_pulse),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.success.withValues(
                                      alpha: 0.22,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 3.5,
                                        backgroundColor: Color(0xFF4ADE80),
                                      ),
                                      SizedBox(width: 7),
                                      Text(
                                        'LIVE IN QUEUE',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.8,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                number.startsWith('#') ? number : '#$number',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 52,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1,
                                ),
                              ),
                              if (org.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  org,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                              if (svc.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  svc,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            children: [
                              const Text(
                                'Show this pass upon arrival',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: QrImageView(
                                  data:
                                      'queueless://queue/${ticket?['id'] ?? number}',
                                  size: 148,
                                  backgroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _stat(
                          surface,
                          border,
                          muted,
                          accent,
                          LucideIcons.users,
                          ahead,
                          'Ahead of you',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _stat(
                          surface,
                          border,
                          muted,
                          AppColors.warning,
                          LucideIcons.clock,
                          '$wait min',
                          'Est. wait',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Leave Queue',
                    variant: AppButtonVariant.danger,
                    loading: _leaving,
                    onPressed: _leaveQueue,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _stat(
    Color surface,
    Color border,
    Color muted,
    Color iconColor,
    IconData icon,
    String value,
    String label,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: iconColor),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: muted, fontSize: 12)),
        ],
      ),
    );
  }
}
