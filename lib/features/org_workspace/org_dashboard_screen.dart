import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/shimmer_card.dart';

class OrgDashboardScreen extends StatefulWidget {
  const OrgDashboardScreen({super.key});

  @override
  State<OrgDashboardScreen> createState() => _OrgDashboardScreenState();
}

class _OrgDashboardScreenState extends State<OrgDashboardScreen> {
  static const _endpoint = '/organization/dashboard/';

  Map<String, dynamic> _data = {};
  List<Map<String, dynamic>> _services = [];
  List<Map<String, dynamic>> _workers = [];
  bool _loading = true;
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
        // Fallback: compute live KPIs from /appointments/ & /manage/organizations/
        final apptsRes = await api.dio.get('/appointments/');
        final orgsRes = await api.dio.get('/manage/organizations/');
        final aptRaw = apptsRes.data is Map
            ? (apptsRes.data['results'] ?? [])
            : apptsRes.data;
        final orgRaw = orgsRes.data is Map
            ? (orgsRes.data['results'] ?? [])
            : orgsRes.data;

        final now = DateTime.now();
        int todayCount = 0;
        int queueCount = 0;
        num revToday = 0;

        if (aptRaw is List) {
          for (final item in aptRaw) {
            if (item is! Map) continue;
            final st = '${item['status'] ?? ''}'.toLowerCase();
            if (st != 'completed' &&
                st != 'cancelled' &&
                st != 'rejected' &&
                st != 'no_show') {
              queueCount++;
            }
            final rawDt = item['start_at'] ?? item['scheduled_at'];
            final dt = rawDt != null
                ? DateTime.tryParse('$rawDt')?.toLocal()
                : null;
            final isToday =
                dt != null &&
                dt.year == now.year &&
                dt.month == now.month &&
                dt.day == now.day;
            if (isToday) {
              todayCount++;
              if (st == 'completed') {
                revToday +=
                    num.tryParse(
                      '${item['price'] ?? item['service']?['price'] ?? 0}',
                    ) ??
                    0;
              }
            }
          }
        }

        num? rating;
        if (orgRaw is List && orgRaw.isNotEmpty && orgRaw.first is Map) {
          rating = num.tryParse('${orgRaw.first['rating_avg'] ?? 5.0}');
        }

        summary = {
          'bookings_today': todayCount,
          'in_queue': queueCount,
          'revenue_today': revToday,
          'avg_rating': rating ?? 5.0,
        };
      }

      // Preload services & workers for quick modal sheets
      List<Map<String, dynamic>> svcs = [];
      List<Map<String, dynamic>> wrks = [];
      try {
        final sRes = await api.dio.get('/manage/services/');
        final sRaw = sRes.data is Map
            ? (sRes.data['results'] ?? [])
            : sRes.data;
        if (sRaw is List) {
          svcs = sRaw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {}
      try {
        final wRes = await api.dio.get('/manage/workers/');
        final wRaw = wRes.data is Map
            ? (wRes.data['results'] ?? [])
            : wRes.data;
        if (wRaw is List) {
          wrks = wRaw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _data = summary;
        _services = svcs;
        _workers = wrks;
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

  void _showListSheet(
    String title,
    List<Map<String, dynamic>> items,
    String emptyText, {
    required bool isService,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;

    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(emptyText, style: TextStyle(color: muted)),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: items.length,
                    separatorBuilder: (c, i) => Divider(color: border),
                    itemBuilder: (c, i) {
                      final item = items[i];
                      final name = '${item['name'] ?? ''}';
                      final sub = isService
                          ? '${_naira(num.tryParse('${item['price']}'))} · ${item['duration_minutes'] ?? 45} mins'
                          : '${item['role_title'] ?? 'Specialist'}';
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: accent.withValues(alpha: 0.12),
                          child: Icon(
                            isService ? LucideIcons.scissors : LucideIcons.user,
                            size: 17,
                            color: accent,
                          ),
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(sub, style: TextStyle(color: muted)),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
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
      appBar: AppBar(title: const Text('Organization')),
      body: _loading
          ? const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  ShimmerCard(height: 110),
                  SizedBox(height: 14),
                  ShimmerCard(height: 110),
                  SizedBox(height: 14),
                  ShimmerCard(height: 110),
                ],
              ),
            )
          : _error != null
          ? EmptyState(
              icon: LucideIcons.wifiOff,
              title: 'Could not load dashboard',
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
                  // Header Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isDark
                            ? [AppColors.darkSurface, AppColors.darkElevated]
                            : [AppColors.navy, const Color(0xFF16435E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: isDark ? Border.all(color: border) : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ORGANIZATION WORKSPACE',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                            color: isDark
                                ? AppColors.tealBright
                                : const Color(0xFF99F6E4),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Business Dashboard',
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Live snapshot of today's bookings and queue.",
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.32,
                    children: [
                      _kpi(
                        surface,
                        border,
                        muted,
                        accent,
                        LucideIcons.calendar,
                        "Today's Bookings",
                        _count('bookings_today'),
                      ),
                      _kpi(
                        surface,
                        border,
                        muted,
                        AppColors.warning,
                        LucideIcons.clock,
                        'In Queue Now',
                        _count('in_queue'),
                      ),
                      _kpi(
                        surface,
                        border,
                        muted,
                        AppColors.success,
                        LucideIcons.wallet,
                        'Revenue Today',
                        _naira(_num('revenue_today')),
                      ),
                      _kpi(
                        surface,
                        border,
                        muted,
                        AppColors.warning,
                        LucideIcons.star,
                        'Avg Rating',
                        _rating(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  AppButton(
                    label: 'View Live Queue',
                    icon: LucideIcons.listOrdered,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      context.push('/appointments');
                    },
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Services Menu (${_services.length})',
                    variant: AppButtonVariant.secondary,
                    icon: LucideIcons.scissors,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      _showListSheet(
                        'Services Menu',
                        _services,
                        'No services created yet.',
                        isService: true,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  AppButton(
                    label: 'Team & Specialists (${_workers.length})',
                    variant: AppButtonVariant.secondary,
                    icon: LucideIcons.users,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      _showListSheet(
                        'Team & Specialists',
                        _workers,
                        'No specialists added yet.',
                        isService: false,
                      );
                    },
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
