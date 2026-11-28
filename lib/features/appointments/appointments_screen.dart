import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/models/organization_model.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/status_badge.dart';

class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  List<AppointmentModel> _all = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await DataService(context.read<ApiClient>()).fetchAppointments();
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
    if (kind == 'upcoming') {
      return _all
          .where((a) =>
              a.status != 'cancelled' &&
              a.status != 'completed')
          .toList();
    }
    if (kind == 'past') {
      return _all.where((a) => a.status == 'completed').toList();
    }
    return _all.where((a) => a.status == 'cancelled').toList();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My appointments'),
        bottom: TabBar(
          controller: _tabs,
          labelColor: isDark ? AppColors.tealBright : AppColors.teal,
          unselectedLabelColor: AppColors.mutedText,
          indicatorColor: isDark ? AppColors.tealBright : AppColors.teal,
          tabs: const [
            Tab(text: 'Upcoming'),
            Tab(text: 'Past'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? EmptyState(
                  icon: LucideIcons.wifiOff,
                  title: 'Could not load',
                  subtitle: _error,
                  actionLabel: 'Retry',
                  onAction: _load,
                )
              : TabBarView(
                  controller: _tabs,
                  children: [
                    _list(context, isDark, _filter('upcoming')),
                    _list(context, isDark, _filter('past')),
                    _list(context, isDark, _filter('cancelled')),
                  ],
                ),
    );
  }

  Widget _list(BuildContext context, bool isDark, List<AppointmentModel> items) {
    if (items.isEmpty) {
      return const EmptyState(
        icon: LucideIcons.calendar,
        title: 'No appointments',
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.teal,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final a = items[i];
          return InkWell(
            onTap: () => context.push('/appointments/${a.id}'),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.calendar,
                      color: isDark ? AppColors.tealBright : AppColors.teal),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${a.serviceName} · ${a.organizationName}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        Text(
                          a.dateTime?.toLocal().toString().substring(0, 16) ?? '',
                          style: const TextStyle(
                              color: AppColors.mutedText, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        StatusBadge.fromStatus(a.status),
                      ],
                    ),
                  ),
                  const Icon(LucideIcons.chevronRight,
                      color: AppColors.mutedText, size: 18),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
