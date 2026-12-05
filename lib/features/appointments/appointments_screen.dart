import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/models/organization_model.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/shimmer_card.dart';
import '../../core/widgets/status_badge.dart';
import '../home/shell_screen.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen>
    with SingleTickerProviderStateMixin {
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

  late final TabController _tabs;
  Timer? _clock;
  List<AppointmentModel> _all = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await DataService(
        context.read<ApiClient>(),
      ).fetchAppointments(scope: 'personal');
      if (!mounted) return;
      setState(() {
        _all = list;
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

  List<AppointmentModel> _filter(String kind) {
    final now = DateTime.now();

    bool isClosed(AppointmentModel a) {
      final s = a.status.toLowerCase();
      return s == 'cancelled' || s == 'rejected' || s == 'no_show';
    }

    bool isPast(AppointmentModel a) {
      if (isClosed(a)) return false;
      if (a.status.toLowerCase() == 'completed') return true;
      final end = a.effectiveEndTime?.toLocal();
      return end != null && !end.isAfter(now);
    }

    if (kind == 'upcoming') {
      return _all.where((a) => !isClosed(a) && !isPast(a)).toList();
    }
    if (kind == 'past') {
      return _all.where(isPast).toList();
    }
    return _all.where(isClosed).toList();
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Scheduled';
    final l = dt.toLocal();
    final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final m = l.minute.toString().padLeft(2, '0');
    final ap = l.hour >= 12 ? 'PM' : 'AM';
    return '${_weekdays[l.weekday - 1]}, ${l.day} ${_months[l.month - 1]} · $h:$m $ap';
  }

  String _formatPrice(int price) =>
      '₦${price.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

  @override
  void dispose() {
    _clock?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;
    final border = isDark ? AppColors.darkBorder : AppColors.border;

    final upcoming = _filter('upcoming');
    final past = _filter('past');
    final cancelled = _filter('cancelled');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Open menu',
          onPressed: () => ShellScreen.openDrawer(context),
        ),
        title: const Text('My Bookings'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: accent,
          unselectedLabelColor: muted,
          indicatorColor: accent,
          indicatorWeight: 2.5,
          dividerColor: border,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
          tabs: [
            Tab(text: 'Upcoming (${upcoming.length})'),
            Tab(text: 'Past (${past.length})'),
            Tab(text: 'Closed (${cancelled.length})'),
          ],
        ),
      ),
      body: _loading
          ? const ShimmerList(count: 4, itemHeight: 96)
          : _error != null
          ? EmptyState(
              icon: LucideIcons.wifiOff,
              title: 'Could not load bookings',
              subtitle: _error,
              actionLabel: 'Retry',
              onAction: _load,
            )
          : TabBarView(
              controller: _tabs,
              children: [
                _list(context, isDark, upcoming, allowExplore: true),
                _list(context, isDark, past),
                _list(context, isDark, cancelled),
              ],
            ),
    );
  }

  Widget _list(
    BuildContext context,
    bool isDark,
    List<AppointmentModel> items, {
    bool allowExplore = false,
  }) {
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    if (items.isEmpty) {
      return EmptyState(
        icon: LucideIcons.calendar,
        title: 'No bookings here',
        subtitle: allowExplore
            ? 'Browse verified clinics, salons, and businesses to reserve a slot.'
            : 'Nothing in this category yet.',
        actionLabel: allowExplore ? 'Explore Services' : null,
        onAction: allowExplore ? () => context.go('/explore') : null,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: accent,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        itemCount: items.length,
        separatorBuilder: (c, i) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final a = items[i];
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 250 + (i.clamp(0, 6) * 55)),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: t,
              child: Transform.translate(
                offset: Offset(0, (1 - t) * 14),
                child: child,
              ),
            ),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                context.push('/appointments/${a.id}');
              },
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.14 : 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        LucideIcons.calendar,
                        color: accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.serviceName.isNotEmpty
                                ? a.serviceName
                                : 'Appointment',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.organizationName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 13),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatDate(a.dateTime),
                            style: TextStyle(
                              color: muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              StatusBadge.fromStatus(a.status),
                              if (a.price > 0) ...[
                                const SizedBox(width: 8),
                                Text(
                                  _formatPrice(a.price),
                                  style: TextStyle(
                                    color: accent,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(LucideIcons.chevronRight, color: muted, size: 18),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
