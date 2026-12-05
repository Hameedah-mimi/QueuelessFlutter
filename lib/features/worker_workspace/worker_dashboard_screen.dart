import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/shimmer_card.dart';

class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({super.key});

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  static const _endpoint = '/worker/dashboard/';

  Map<String, dynamic> _data = {};
  bool _loading = true;
  bool _starting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      Map<String, dynamic> summary = {};
      try {
        final res = await api.dio.get(_endpoint);
        if (res.data is Map) {
          summary = Map<String, dynamic>.from(res.data as Map);
        }
      } catch (_) {
        // Fallback: compute from /appointments/
        final res = await api.dio.get('/appointments/');
        final raw = res.data is Map ? (res.data['results'] ?? []) : res.data;
        int clientsToday = 0;
        int completed = 0;
        num earned = 0;
        Map<String, dynamic>? nextApt;
        final now = DateTime.now();

        if (raw is List) {
          for (final item in raw) {
            if (item is! Map) continue;
            final m = Map<String, dynamic>.from(item);
            final st = '${m['status'] ?? ''}'.toLowerCase();
            final rawDt = m['start_at'] ?? m['scheduled_at'];
            final dt = rawDt != null
                ? DateTime.tryParse('$rawDt')?.toLocal()
                : null;
            final isToday =
                dt != null &&
                dt.year == now.year &&
                dt.month == now.month &&
                dt.day == now.day;

            if (isToday) clientsToday++;
            if (st == 'completed') {
              completed++;
              earned +=
                  num.tryParse(
                    '${m['price'] ?? m['service']?['price'] ?? 0}',
                  ) ??
                  0;
            }
            if (nextApt == null &&
                st != 'completed' &&
                st != 'cancelled' &&
                st != 'rejected' &&
                st != 'no_show') {
              nextApt = {
                'id': m['id'],
                'scheduled_at': m['start_at'] ?? m['scheduled_at'],
                'client_name': m['customer_name'] ?? 'Client',
                'service_name': m['service_name'] ?? 'Service',
                'duration_minutes':
                    m['duration'] ?? m['duration_minutes'] ?? 45,
                'price': m['price'] ?? m['service']?['price'],
              };
            }
          }
        }
        summary = {
          'clients_today': clientsToday,
          'completed': completed,
          'earned': earned,
          'next_appointment': nextApt,
        };
      }

      if (!mounted) return;
      setState(() {
        _data = summary;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiClient.extractError(e);
        _loading = false;
      });
    }
  }

  Future<void> _startNextSession() async {
    final next = _next;
    final id = next?['id'];
    final messenger = ScaffoldMessenger.of(context);
    if (id == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No upcoming session to start right now.'),
        ),
      );
      return;
    }

    setState(() => _starting = true);
    try {
      await context.read<ApiClient>().dio.post('/appointments/$id/start/');
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      messenger.showSnackBar(const SnackBar(content: Text('Session started')));
      _load();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ApiClient.extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  num? _num(String key) => num.tryParse('${_data[key]}');

  String _count(String key) {
    final v = _num(key);
    return v == null ? '—' : '${v.round()}';
  }

  String _naira(num? v) {
    if (v == null) return '—';
    final s = v.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return '₦$buf';
  }

  String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
  }

  String _until(DateTime t) {
    final m = t.difference(DateTime.now()).inMinutes;
    if (m <= 0) return 'Starting now';
    if (m < 60) return 'In $m mins';
    final h = m ~/ 60;
    final r = m % 60;
    return r == 0 ? 'In ${h}h' : 'In ${h}h ${r}m';
  }

  Map<String, dynamic>? get _next {
    final n = _data['next_appointment'];
    return n is Map ? Map<String, dynamic>.from(n) : null;
  }

  Widget _nextCard(
    bool isDark,
    Color accent,
    Color surface,
    Color border,
    Color muted,
  ) {
    final next = _next;
    final rawWhen = next?['start_at'] ?? next?['scheduled_at'];
    final when = rawWhen == null
        ? null
        : DateTime.tryParse('$rawWhen')?.toLocal();

    Widget inner;
    if (next == null || when == null) {
      inner = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CURRENT FOCUS',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'All caught up — no upcoming appointments',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
      );
    } else {
      final parts = <String>[];
      final client = '${next['client_name'] ?? ''}'.trim();
      final service = '${next['service_name'] ?? ''}'.trim();
      if (client.isNotEmpty) parts.add(client);
      if (service.isNotEmpty) parts.add(service);
      final mins = num.tryParse('${next['duration_minutes']}');
      if (mins != null) parts.add('${mins.round()} mins');
      final price = num.tryParse('${next['price']}');
      if (price != null) parts.add(_naira(price));

      final now = DateTime.now();
      final isToday =
          when.year == now.year &&
          when.month == now.month &&
          when.day == now.day;

      inner = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'NEXT APPOINTMENT',
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _until(when),
                  style: TextStyle(
                    color: accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _clock(when),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
          ),
          if (!isToday)
            Text(
              '${when.day}/${when.month}',
              style: TextStyle(color: muted, fontSize: 13),
            ),
          const SizedBox(height: 6),
          if (parts.isNotEmpty)
            Text(
              parts.join(' · '),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightTeal,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? border : accent.withValues(alpha: 0.25),
        ),
      ),
      child: inner,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    return Scaffold(
      appBar: AppBar(title: const Text('Specialist Console')),
      body: _loading
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  ShimmerCard(height: 96),
                  SizedBox(height: 14),
                  ShimmerCard(height: 130),
                ],
              ),
            )
          : _error != null
          ? EmptyState(
              icon: LucideIcons.wifiOff,
              title: 'Could not load console',
              subtitle: _error,
              actionLabel: 'Retry',
              onAction: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              color: accent,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Your Day',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _kpi(
                          surface,
                          border,
                          muted,
                          accent,
                          LucideIcons.users,
                          'Clients',
                          _count('clients_today'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpi(
                          surface,
                          border,
                          muted,
                          AppColors.success,
                          LucideIcons.checkCircle,
                          'Completed',
                          _count('completed'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _kpi(
                          surface,
                          border,
                          muted,
                          AppColors.warning,
                          LucideIcons.wallet,
                          'Earned',
                          _naira(_num('earned')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _nextCard(isDark, accent, surface, border, muted),
                  const SizedBox(height: 22),
                  AppButton(
                    label: 'Start Next Session',
                    icon: LucideIcons.play,
                    loading: _starting,
                    onPressed: _next != null ? _startNextSession : null,
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Refresh Schedule',
                    variant: AppButtonVariant.secondary,
                    icon: LucideIcons.clock,
                    onPressed: _load,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _kpi(
    Color surface,
    Color border,
    Color muted,
    Color iconColor,
    IconData icon,
    String label,
    String value,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(height: 8),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(color: muted, fontSize: 11.5),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
