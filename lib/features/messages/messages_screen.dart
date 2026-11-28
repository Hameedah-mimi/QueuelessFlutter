import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<Map<String, dynamic>> _items = [];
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
      final res = await api.dio.get('/chat/conversations/');
      final data = res.data;
      // Accept either a plain list or a paginated {"results": [...]} response.
      final raw = data is Map ? (data['results'] ?? data['data'] ?? []) : data;
      final items = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final e in raw) {
          if (e is Map) items.add(Map<String, dynamic>.from(e));
        }
      }
      if (!mounted) return;
      setState(() {
        _items = items;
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

  String _title(Map<String, dynamic> c) {
    final org = c['organization'];
    if (org is Map && org['name'] != null) return org['name'].toString();
    for (final k in ['organization_name', 'title', 'name']) {
      final v = c[k];
      if (v != null && v.toString().isNotEmpty) return v.toString();
    }
    return 'Conversation';
  }

  String _preview(Map<String, dynamic> c) {
    final last = c['last_message'];
    if (last is Map) {
      for (final k in ['text', 'body', 'content', 'message']) {
        final v = last[k];
        if (v != null && v.toString().isNotEmpty) return v.toString();
      }
      return '';
    }
    return last?.toString() ?? '';
  }

  Widget _body() {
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

    if (_items.isEmpty) {
      return const EmptyState(
        icon: LucideIcons.messageCircle,
        title: 'No conversations yet',
        subtitle: 'Message a business after you book or join a queue.',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        itemCount: _items.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final c = _items[i];
          final title = _title(c);
          final preview = _preview(c);
          return ListTile(
            leading: CircleAvatar(
              child: Text(title.isEmpty ? '?' : title[0].toUpperCase()),
            ),
            title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: preview.isEmpty
                ? null
                : Text(preview, maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: _body(),
    );
  }
}
