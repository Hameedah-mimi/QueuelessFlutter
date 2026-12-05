import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/shimmer_card.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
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
      ).fetchNotifications();
      if (!mounted) return;
      setState(() {
        _items = list;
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

  Future<void> _markRead(int index) async {
    final item = _items[index];
    final id = item['id'];
    setState(() => _items[index]['is_read'] = true);
    if (id != null) {
      try {
        await context.read<ApiClient>().dio.post('/notifications/$id/read/');
      } catch (_) {}
    }
  }

  IconData _iconFor(Map<String, dynamic> n) {
    final txt = '${n['kind'] ?? ''} ${n['title'] ?? ''} ${n['body'] ?? ''}'
        .toLowerCase();
    if (txt.contains('booking') || txt.contains('appointment')) {
      return LucideIcons.calendar;
    }
    if (txt.contains('queue') || txt.contains('ticket')) {
      return LucideIcons.clock;
    }
    return LucideIcons.bell;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (_items.isNotEmpty)
            TextButton.icon(
              onPressed: () async {
                HapticFeedback.selectionClick();
                try {
                  await context.read<ApiClient>().dio.post(
                    '/notifications/read-all/',
                  );
                  _load();
                } catch (_) {}
              },
              icon: Icon(Icons.done_all_rounded, size: 17, color: accent),
              label: Text(
                'Read all',
                style: TextStyle(color: accent, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
      body: _loading
          ? const ShimmerList(count: 5, itemHeight: 82)
          : _error != null
          ? EmptyState(
              icon: LucideIcons.wifiOff,
              title: 'Could not load notifications',
              subtitle: _error,
              actionLabel: 'Retry',
              onAction: _load,
            )
          : _items.isEmpty
          ? const EmptyState(
              icon: LucideIcons.bell,
              title: 'All caught up',
              subtitle: 'Booking and queue updates will appear here.',
            )
          : RefreshIndicator(
              onRefresh: _load,
              color: accent,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: _items.length,
                separatorBuilder: (c, i) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final n = _items[i];
                  final unread = n['is_read'] != true && n['read'] != true;
                  return TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: Duration(
                      milliseconds: 220 + (i.clamp(0, 6) * 45),
                    ),
                    curve: Curves.easeOutCubic,
                    builder: (context, t, child) => Opacity(
                      opacity: t,
                      child: Transform.translate(
                        offset: Offset(0, (1 - t) * 10),
                        child: child,
                      ),
                    ),
                    child: InkWell(
                      onTap: unread ? () => _markRead(i) : null,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: unread
                              ? accent.withValues(alpha: isDark ? 0.10 : 0.06)
                              : surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: unread
                                ? accent.withValues(alpha: 0.35)
                                : border,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: isDark ? 0.15 : 0.11,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(_iconFor(n), size: 18, color: accent),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${n['title'] ?? n['message'] ?? 'Notification'}',
                                          style: TextStyle(
                                            fontWeight: unread
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                      ),
                                      if (unread)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${n['body'] ?? n['message'] ?? ''}',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
