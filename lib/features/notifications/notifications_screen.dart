import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';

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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () async {
              try {
                await context.read<ApiClient>().dio.post(
                  '/notifications/read-all/',
                );
                _load();
              } catch (_) {}
            },
            child: Text(
              'Mark all read',
              style: TextStyle(
                color: isDark ? AppColors.tealBright : AppColors.teal,
              ),
            ),
          ),
        ],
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
          : _items.isEmpty
          ? const EmptyState(icon: LucideIcons.bell, title: 'No notifications')
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                itemCount: _items.length,
                separatorBuilder: (context, index) => Divider(
                  height: 1,
                  color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
                itemBuilder: (context, i) {
                  final n = _items[i];
                  final unread = n['is_read'] != true && n['read'] != true;
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          (isDark ? AppColors.tealBright : AppColors.teal)
                              .withValues(alpha: 0.12),
                      child: Icon(
                        LucideIcons.bell,
                        size: 18,
                        color: isDark ? AppColors.tealBright : AppColors.teal,
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${n['title'] ?? n['message'] ?? 'Notification'}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (unread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.teal,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text('${n['body'] ?? n['message'] ?? ''}'),
                  );
                },
              ),
            ),
    );
  }
}
