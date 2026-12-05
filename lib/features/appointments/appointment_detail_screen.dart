import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/status_badge.dart';

class AppointmentDetailScreen extends StatefulWidget {
  final String id;
  const AppointmentDetailScreen({super.key, required this.id});

  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  Map<String, dynamic>? data;
  bool loading = true;
  bool cancelling = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final res = await context.read<ApiClient>().dio.get(
        '/appointments/${widget.id}/',
      );
      if (!mounted) return;
      setState(() {
        data = Map<String, dynamic>.from(res.data as Map);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = ApiClient.extractError(e);
        loading = false;
      });
    }
  }

  Future<void> _confirmAndCancel() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Appointment?'),
        content: const Text(
          'Are you sure you want to cancel this booking? This slot will be released for others.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Booking'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Yes, Cancel',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => cancelling = true);
    try {
      await DataService(context.read<ApiClient>()).cancelAppointment(widget.id);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Appointment cancelled')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => cancelling = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    }
  }

  String _whenText() {
    final raw = data?['start_at'] ?? data?['scheduled_at'];
    if (raw != null) {
      final dt = DateTime.tryParse(raw.toString())?.toLocal();
      if (dt != null) {
        final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
        final m = dt.minute.toString().padLeft(2, '0');
        final ap = dt.hour >= 12 ? 'PM' : 'AM';
        return '${_weekdays[dt.weekday - 1]}, ${dt.day} ${_months[dt.month - 1]} · $h:$m $ap';
      }
    }
    final d = data?['date']?.toString() ?? '';
    final t = data?['time']?.toString() ?? '';
    if (d.isNotEmpty || t.isNotEmpty) return '$d $t'.trim();
    return 'Scheduled';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    final serviceName =
        '${data?['service_name'] ?? data?['service']?['name'] ?? 'Appointment'}';
    final orgName =
        '${data?['organization_name'] ?? data?['organization']?['name'] ?? ''}';
    final workerName =
        '${data?['worker_name'] ?? data?['worker']?['name'] ?? 'Assigned Specialist'}';
    final price = '${data?['price'] ?? data?['service']?['price'] ?? ''}';
    final status = '${data?['status'] ?? 'pending'}'.toLowerCase();
    final isTerminal =
        status == 'cancelled' ||
        status == 'completed' ||
        status == 'rejected' ||
        status == 'no_show';

    return Scaffold(
      appBar: AppBar(title: const Text('Booking Details')),
      body: loading
          ? const LoadingView(message: 'Loading booking…')
          : error != null
          ? EmptyState(
              icon: LucideIcons.wifiOff,
              title: 'Could not load appointment',
              subtitle: error,
              actionLabel: 'Retry',
              onAction: _load,
            )
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * 14),
                  child: child,
                ),
              ),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Header Pass Card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [AppColors.darkSurface, AppColors.darkElevated]
                            : [AppColors.navy, const Color(0xFF16435E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: isDark ? Border.all(color: border) : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'BOOKING #${widget.id}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const Spacer(),
                            StatusBadge.fromStatus(status),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          serviceName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (orgName.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            orgName,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Schedule & Payment Details
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      children: [
                        _row(
                          LucideIcons.clock,
                          'Scheduled Time',
                          _whenText(),
                          accent,
                          muted,
                        ),
                        Divider(color: border, height: 22),
                        _row(
                          LucideIcons.user,
                          'Specialist',
                          workerName,
                          accent,
                          muted,
                        ),
                        Divider(color: border, height: 22),
                        _row(
                          LucideIcons.wallet,
                          'Pay at Venue',
                          price.isEmpty ? 'Pay at venue' : '₦$price',
                          accent,
                          muted,
                          boldValue: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // QR Digital Check-in Pass
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: border),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Digital Check-in Pass',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Present this QR code when you arrive at the venue.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: muted, fontSize: 12.5),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: QrImageView(
                            data: 'queueless://appointment/${widget.id}',
                            size: 156,
                            backgroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (!isTerminal)
                    AppButton(
                      label: 'Cancel Appointment',
                      variant: AppButtonVariant.danger,
                      loading: cancelling,
                      onPressed: _confirmAndCancel,
                    ),
                ],
              ),
            ),
    );
  }

  Widget _row(
    IconData icon,
    String k,
    String v,
    Color accent,
    Color muted, {
    bool boldValue = false,
  }) {
    return Row(
      children: [
        Icon(icon, size: 17, color: accent),
        const SizedBox(width: 10),
        Text(k, style: TextStyle(color: muted, fontSize: 13.5)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            v,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: boldValue ? FontWeight.w800 : FontWeight.w600,
              fontSize: boldValue ? 15.5 : 13.5,
              color: boldValue ? accent : null,
            ),
          ),
        ),
      ],
    );
  }
}
