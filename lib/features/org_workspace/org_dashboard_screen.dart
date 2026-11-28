import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/loading_view.dart';

class OrgDashboardScreen extends StatefulWidget {
  const OrgDashboardScreen({super.key});

  @override
  State<OrgDashboardScreen> createState() => _OrgDashboardScreenState();
}

class _OrgDashboardScreenState extends State<OrgDashboardScreen> {
  // Change this if your Django route for the business dashboard is different.
  // The backend should work out which organization it is from the login token.
  // Expected response:
  // {"bookings_today": 18, "in_queue": 6, "revenue_today": 245000, "avg_rating": 4.8}
  static const _endpoint = '/organization/dashboard/';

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

  // The backend may send numbers as text (for example "245000.00"),
  // so read every value through num.tryParse.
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

  String _rating() {
    final v = _num('avg_rating');
    return v == null ? '—' : v.toStringAsFixed(1);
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
            'Business dashboard',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            "Today's overview",
            style: TextStyle(color: AppColors.mutedText),
          ),
          const SizedBox(height: 20),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.4,
            children: [
              _kpi(isDark, "Today's bookings", _count('bookings_today')),
              _kpi(isDark, 'In queue now', _count('in_queue')),
              _kpi(isDark, 'Revenue today', _naira(_num('revenue_today'))),
              _kpi(isDark, 'Avg rating', _rating()),
            ],
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'View live queue',
            onPressed: () {},
            icon: LucideIcons.listOrdered,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Manage services',
            variant: AppButtonVariant.secondary,
            onPressed: () {},
            icon: LucideIcons.scissors,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: 'Team & workers',
            variant: AppButtonVariant.secondary,
            onPressed: () {},
            icon: LucideIcons.users,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Organization')),
      body: _content(isDark),
    );
  }

  Widget _kpi(bool isDark, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
