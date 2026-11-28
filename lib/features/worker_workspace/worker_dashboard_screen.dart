import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/loading_view.dart';

class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({super.key});

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  // Change this if your Django route for the worker dashboard is different.
  // The backend should work out which worker it is from the login token.
  // Expected response:
  // {
  //   "clients_today": 5, "completed": 1, "earned": 15000,
  //   "next_appointment": {
  //     "scheduled_at": "2026-11-23T10:00:00Z", "client_name": "...",
  //     "service_name": "...", "duration_minutes": 90, "price": 20000
  //   }   // or null when there is nothing coming up
  // }
  static const _endpoint = '/worker/dashboard/';

  Map<String, dynamic> _data = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    try {
      final res = await api.dio.get(_endpoint);
      final body = res.data;
      if (!mounted) return;
      setState(() {
        _data = body is Map ? Map<String, dynamic>.from(body) : {};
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

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _load();
  }

  // The backend may send numbers as text, so read values through num.tryParse.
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

  Widget _nextCard(bool isDark) {
    final next = _next;
    final when = next == null
        ? null
        : DateTime.tryParse('${next['scheduled_at']}')?.toLocal();

    Widget inner;
    if (next == null || when == null) {
      inner = const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Next appointment',
            style: TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          SizedBox(height: 8),
          Text(
            'No upcoming appointments',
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
          const Text(
            'Next appointment',
            style: TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            _clock(when),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          if (!isToday)
            Text(
              '${when.day}/${when.month}',
              style: const TextStyle(color: AppColors.mutedText),
            ),
          const SizedBox(height: 4),
          if (parts.isNotEmpty) Text(parts.join(' · ')),
          const SizedBox(height: 8),
          Text(
            _until(when),
            style: TextStyle(
              color: isDark ? AppColors.tealBright : AppColors.teal,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightTeal,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
      ),
      child: inner,
    );
  }

  Widget _content(bool isDark) {
    if (_loading) return const LoadingView();

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Your day',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _kpi(isDark, 'Clients today', _count('clients_today')),
              ),
              const SizedBox(width: 12),
              Expanded(child: _kpi(isDark, 'Completed', _count('completed'))),
              const SizedBox(width: 12),
              Expanded(child: _kpi(isDark, 'Earned', _naira(_num('earned')))),
            ],
          ),
          const SizedBox(height: 20),
          _nextCard(isDark),
          const SizedBox(height: 20),
          AppButton(
            label: 'Start session',
            onPressed: () {},
            icon: LucideIcons.play,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Availability',
            variant: AppButtonVariant.secondary,
            onPressed: () {},
            icon: LucideIcons.clock,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Specialist')),
      body: _content(isDark),
    );
  }

  Widget _kpi(bool isDark, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: const TextStyle(color: AppColors.mutedText, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
