import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/config/api_config.dart';
import '../../core/services/api_client.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/shimmer_card.dart';
import '../home/shell_screen.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _bookedClients = [];
  bool _loading = true;
  String? _error;
  String? _lastWorkspace;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ws = context.watch<AppState>().workspace;
    if (_lastWorkspace != null && _lastWorkspace != ws) {
      _load();
    }
    _lastWorkspace = ws;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<ApiClient>();
    final state = context.read<AppState>();
    final isOrg = state.isOrgMode;
    final orgId = state.activeOrgId;

    try {
      final res = await api.dio.get(
        '/chat/conversations/',
        queryParameters: {
          'scope': isOrg ? 'organization' : 'personal',
          if (isOrg && orgId != null) 'organization_id': orgId,
        },
      );
      final data = res.data;
      final raw = data is Map ? (data['results'] ?? data['data'] ?? []) : data;
      final items = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final e in raw) {
          if (e is Map) items.add(Map<String, dynamic>.from(e));
        }
      }

      List<Map<String, dynamic>> clients = [];
      if (isOrg) {
        try {
          final cRes = await api.dio.get(
            '/chat/booked-customers/',
            queryParameters: {if (orgId != null) 'organization_id': orgId},
          );
          if (cRes.data is List) {
            clients = (cRes.data as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _items = items;
        _bookedClients = clients;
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

  Future<void> _openBookedClient(Map<String, dynamic> client) async {
    try {
      final res = await context.read<ApiClient>().dio.post(
        '/chat/conversations/start/',
        data: {
          'organization_id': client['organization_id'],
          'customer_id': client['customer_id'],
        },
      );
      if (!mounted) return;
      final conv = Map<String, dynamic>.from(res.data as Map);
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => _ChatThreadScreen(
            conversationId: '${conv['id'] ?? conv['pk']}',
            title: '${client['name'] ?? 'Client'}',
            subtitle: '${client['last_service'] ?? 'Booked Client'}',
            avatarUrl: '${client['avatar_url'] ?? ''}',
          ),
        ),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    }
  }

  String _title(Map<String, dynamic> c) {
    for (final k in ['title', 'name', 'organization_name', 'customer_name']) {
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

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _items
        : _items.where((c) => _title(c).toLowerCase().contains(q)).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Open menu',
          onPressed: () => ShellScreen.openDrawer(context),
        ),
        title: Text(state.isOrgMode ? 'Organization Messenger' : 'Messages'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search Messenger…',
                prefixIcon: Icon(LucideIcons.search, size: 18, color: muted),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, size: 18, color: muted),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
            ),
          ),
          if (state.isOrgMode && _bookedClients.isNotEmpty)
            SizedBox(
              height: 92,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'BOOKED CLIENTS · MESSAGE FIRST',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: _bookedClients.length,
                      separatorBuilder: (c, i) => const SizedBox(width: 12),
                      itemBuilder: (context, i) {
                        final client = _bookedClients[i];
                        final name = '${client['name'] ?? 'Client'}';
                        final av = ApiConfig.resolveMediaUrl(
                          client['avatar_url']?.toString(),
                        );
                        return InkWell(
                          onTap: () => _openBookedClient(client),
                          borderRadius: BorderRadius.circular(14),
                          child: SizedBox(
                            width: 58,
                            child: Column(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: accent.withValues(
                                    alpha: 0.14,
                                  ),
                                  backgroundImage: av.isNotEmpty
                                      ? CachedNetworkImageProvider(av)
                                      : null,
                                  child: av.isEmpty
                                      ? Text(
                                          name.isEmpty
                                              ? 'C'
                                              : name[0].toUpperCase(),
                                          style: TextStyle(
                                            color: accent,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  name.split(' ').first,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const ShimmerList(count: 5, itemHeight: 78)
                : _error != null
                ? EmptyState(
                    icon: LucideIcons.wifiOff,
                    title: 'Could not load messages',
                    subtitle: _error,
                    actionLabel: 'Retry',
                    onAction: () {
                      setState(() => _loading = true);
                      _load();
                    },
                  )
                : filtered.isEmpty
                ? EmptyState(
                    icon: LucideIcons.messageCircle,
                    title: 'No conversations yet',
                    subtitle: state.isOrgMode
                        ? 'Tap a booked client above or wait for customer inquiries.'
                        : 'Message any business from its profile.',
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    color: accent,
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (c, i) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final c = filtered[i];
                        final title = _title(c);
                        final preview = _preview(c);
                        final avatar = ApiConfig.resolveMediaUrl(
                          c['avatar_url']?.toString(),
                        );
                        final unread =
                            num.tryParse(
                              '${c['unread_count'] ?? 0}',
                            )?.toInt() ??
                            0;

                        return InkWell(
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _ChatThreadScreen(
                                  conversationId: '${c['id'] ?? c['pk']}',
                                  title: title,
                                  subtitle: '${c['subtitle'] ?? 'Active'}',
                                  avatarUrl: avatar,
                                ),
                              ),
                            );
                            _load();
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: border),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 23,
                                  backgroundColor: accent.withValues(
                                    alpha: isDark ? 0.16 : 0.12,
                                  ),
                                  backgroundImage: avatar.isNotEmpty
                                      ? CachedNetworkImageProvider(avatar)
                                      : null,
                                  child: avatar.isEmpty
                                      ? Text(
                                          title.isEmpty
                                              ? '?'
                                              : title[0].toUpperCase(),
                                          style: TextStyle(
                                            color: accent,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: unread > 0
                                              ? FontWeight.w800
                                              : FontWeight.w700,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        preview.isEmpty
                                            ? 'Tap to open conversation'
                                            : preview,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: muted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (unread > 0) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.darkPrimary
                                          : AppColors.teal,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '$unread',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ] else
                                  Icon(
                                    LucideIcons.chevronRight,
                                    size: 18,
                                    color: muted,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ChatThreadScreen extends StatefulWidget {
  final String conversationId;
  final String title;
  final String subtitle;
  final String avatarUrl;

  const _ChatThreadScreen({
    required this.conversationId,
    required this.title,
    this.subtitle = '',
    this.avatarUrl = '',
  });

  @override
  State<_ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<_ChatThreadScreen> {
  final _draftCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _picker = ImagePicker();
  Timer? _poller;
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _poller = Timer.periodic(const Duration(seconds: 5), (_) {
      _loadMessages(silent: true);
    });
  }

  @override
  void dispose() {
    _poller?.cancel();
    _draftCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool silent = false}) async {
    try {
      final res = await context.read<ApiClient>().dio.get(
        '/chat/conversations/${widget.conversationId}/messages/',
      );
      final data = res.data;
      final raw = data is Map
          ? (data['messages'] ?? data['results'] ?? data['data'] ?? [])
          : data;
      final list = <Map<String, dynamic>>[];
      if (raw is List) {
        for (final m in raw) {
          if (m is Map) list.add(Map<String, dynamic>.from(m));
        }
      }
      if (!mounted) return;
      final prevLen = _messages.length;
      setState(() {
        _messages = list;
        _loading = false;
      });
      if (!silent || list.length > prevLen) {
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted || silent) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send({XFile? imageFile}) async {
    final text = _draftCtrl.text.trim();
    if ((text.isEmpty && imageFile == null) || _sending) return;
    final dio = context.read<ApiClient>().dio;
    setState(() => _sending = true);
    try {
      dynamic payload;
      if (imageFile != null) {
        payload = FormData.fromMap({
          if (text.isNotEmpty) 'text': text,
          'attachment': await MultipartFile.fromFile(
            imageFile.path,
            filename: imageFile.name,
          ),
        });
      } else {
        payload = {'text': text};
      }

      final res = await dio.post(
        '/chat/conversations/${widget.conversationId}/send/',
        data: payload,
      );
      final body = res.data;
      Map<String, dynamic> created;
      if (body is Map && body['message'] is Map) {
        created = Map<String, dynamic>.from(body['message'] as Map);
      } else if (body is Map) {
        created = Map<String, dynamic>.from(body);
      } else {
        created = {'text': text, 'is_me': true};
      }
      if (!mounted) return;
      HapticFeedback.lightImpact();
      _draftCtrl.clear();
      setState(() {
        _messages.add(created);
        _sending = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    }
  }

  Future<void> _pickAndSendImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file != null) {
      await _send(imageFile: file);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.darkPrimary : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.navy,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: Colors.white.withValues(alpha: 0.16),
              backgroundImage: widget.avatarUrl.isNotEmpty
                  ? CachedNetworkImageProvider(widget.avatarUrl)
                  : null,
              child: widget.avatarUrl.isEmpty
                  ? Text(
                      widget.title.isEmpty
                          ? '?'
                          : widget.title[0].toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  if (widget.subtitle.isNotEmpty)
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF99F6E4),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const ShimmerList(count: 4, itemHeight: 56)
                : _messages.isEmpty
                ? const EmptyState(
                    icon: LucideIcons.messageCircle,
                    title: 'Start the conversation',
                    subtitle: 'Send a message or photo below.',
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) {
                      final m = _messages[i];
                      final mine =
                          m['is_me'] == true ||
                          m['is_mine'] == true ||
                          m['is_sender'] == true;
                      final text =
                          '${m['text'] ?? m['content'] ?? m['message'] ?? m['body'] ?? ''}';
                      final attUrl = ApiConfig.resolveMediaUrl(
                        m['attachment_url']?.toString(),
                      );
                      final attName = '${m['attachment_name'] ?? ''}';

                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.78,
                          ),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: mine ? accent : surface,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(mine ? 18 : 4),
                              bottomRight: Radius.circular(mine ? 4 : 18),
                            ),
                            border: mine ? null : Border.all(color: border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (attUrl.isNotEmpty) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: CachedNetworkImage(
                                    imageUrl: attUrl,
                                    fit: BoxFit.cover,
                                    errorWidget: (c, u, e) => Text(
                                      attName.isNotEmpty
                                          ? 'Attachment: $attName'
                                          : 'Attachment',
                                      style: TextStyle(
                                        color: mine ? Colors.white : accent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                if (text.isNotEmpty) const SizedBox(height: 8),
                              ],
                              if (text.isNotEmpty)
                                Text(
                                  text,
                                  style: TextStyle(
                                    fontSize: 14,
                                    height: 1.4,
                                    color: mine
                                        ? Colors.white
                                        : (isDark
                                              ? AppColors.lightText
                                              : AppColors.darkText),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 14, 14),
            decoration: BoxDecoration(
              color: surface,
              border: Border(top: BorderSide(color: border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(LucideIcons.image, color: accent, size: 22),
                    tooltip: 'Send photo',
                    onPressed: _sending ? null : _pickAndSendImage,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _draftCtrl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Write a message…',
                        hintStyle: TextStyle(color: muted),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 46,
                    height: 46,
                    child: Material(
                      color: accent,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: _sending ? null : () => _send(),
                        borderRadius: BorderRadius.circular(14),
                        child: _sending
                            ? const Padding(
                                padding: EdgeInsets.all(13),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
