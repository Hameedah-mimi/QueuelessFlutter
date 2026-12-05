import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/config/api_config.dart';
import '../../core/models/organization_model.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/status_badge.dart';

class OrgProfileScreen extends StatefulWidget {
  final String orgId;
  const OrgProfileScreen({super.key, required this.orgId});

  @override
  State<OrgProfileScreen> createState() => _OrgProfileScreenState();
}

class _OrgProfileScreenState extends State<OrgProfileScreen> {
  OrganizationModel? _org;
  bool _loading = true;
  bool _startingChat = false;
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
      final org = await DataService(
        context.read<ApiClient>(),
      ).fetchOrganization(widget.orgId);
      if (!mounted) return;
      setState(() {
        _org = org;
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

  Future<void> _startChat() async {
    final o = _org;
    if (o == null || _startingChat) return;
    setState(() => _startingChat = true);
    try {
      await context.read<ApiClient>().dio.post(
        '/chat/conversations/start/',
        data: {'organization_id': int.tryParse(o.id) ?? o.id},
      );
      if (!mounted) return;
      HapticFeedback.selectionClick();
      context.go('/messages');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    } finally {
      if (mounted) setState(() => _startingChat = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    if (_loading) {
      return const Scaffold(body: LoadingView(message: 'Loading venue…'));
    }
    if (_error != null || _org == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: LucideIcons.wifiOff,
          title: 'Could not load venue',
          subtitle: _error ?? 'Organization not found.',
          actionLabel: 'Retry',
          onAction: _load,
        ),
      );
    }

    final o = _org!;
    final cover = ApiConfig.resolveMediaUrl(o.coverUrl ?? o.image);
    final logo = ApiConfig.resolveMediaUrl(o.logoUrl);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: isDark
                    ? AppColors.darkBg.withValues(alpha: 0.78)
                    : Colors.white.withValues(alpha: 0.92),
                child: IconButton(
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    size: 20,
                    color: isDark ? AppColors.lightText : AppColors.darkText,
                  ),
                  onPressed: () => context.pop(),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: CircleAvatar(
                  backgroundColor: isDark
                      ? AppColors.darkBg.withValues(alpha: 0.78)
                      : Colors.white.withValues(alpha: 0.92),
                  child: IconButton(
                    icon: Icon(
                      LucideIcons.flag,
                      size: 17,
                      color: isDark ? AppColors.lightText : AppColors.darkText,
                    ),
                    tooltip: 'Report business',
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      context.push(
                        '/report?type=organization&id=${o.id}&name=${Uri.encodeComponent(o.name)}',
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor: isDark
                      ? AppColors.darkBg.withValues(alpha: 0.78)
                      : Colors.white.withValues(alpha: 0.92),
                  child: IconButton(
                    icon: Icon(
                      LucideIcons.share2,
                      size: 18,
                      color: isDark ? AppColors.lightText : AppColors.darkText,
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Share.share('Check out ${o.name} on QueueLess');
                    },
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'org-cover-${o.id}',
                    child: cover.isEmpty
                        ? Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [AppColors.navy, Color(0xFF16435E)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                LucideIcons.building2,
                                size: 48,
                                color: Colors.white.withValues(alpha: 0.5),
                              ),
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: cover,
                            fit: BoxFit.cover,
                            errorWidget: (c, u, e) =>
                                Container(color: AppColors.navy),
                          ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.60),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, (1 - t) * 14),
                  child: child,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title + Logo Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (logo.isNotEmpty) ...[
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: CachedNetworkImage(
                              imageUrl: logo,
                              fit: BoxFit.cover,
                              errorWidget: (c, u, e) =>
                                  Icon(LucideIcons.building2, color: accent),
                            ),
                          ),
                          const SizedBox(width: 14),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (o.category != null && o.category!.isNotEmpty)
                                Text(
                                  o.category!.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                    color: accent,
                                  ),
                                ),
                              const SizedBox(height: 2),
                              Text(
                                o.name,
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Rating & Open Pill
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.star,
                          size: 15,
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          o.rating.toStringAsFixed(1),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          ' (${o.reviewsCount} reviews)',
                          style: TextStyle(color: muted, fontSize: 13),
                        ),
                        const Spacer(),
                        StatusBadge(
                          label: o.isOpen
                              ? (o.closesAt != null
                                    ? 'Open · ${o.closesAt}'
                                    : 'Open')
                              : 'Closed',
                          color: o.isOpen
                              ? AppColors.success
                              : AppColors.mutedText,
                          showDot: o.isOpen,
                        ),
                      ],
                    ),
                    if (o.description != null && o.description!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          o.description!,
                          style: TextStyle(
                            color: muted,
                            fontSize: 13.5,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    // Info & Quick Actions
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        children: [
                          if (o.locationLabel.isNotEmpty)
                            _InfoRow(
                              icon: LucideIcons.mapPin,
                              label: 'Directions',
                              text: o.locationLabel,
                              accent: accent,
                              muted: muted,
                              onTap: () => launchUrl(
                                Uri.parse(
                                  'https://maps.google.com/?q=${Uri.encodeComponent(o.locationLabel)}',
                                ),
                              ),
                            ),
                          if (o.locationLabel.isNotEmpty &&
                              o.phone != null &&
                              o.phone!.isNotEmpty)
                            Divider(color: border, height: 18),
                          if (o.phone != null && o.phone!.isNotEmpty)
                            _InfoRow(
                              icon: LucideIcons.phone,
                              label: 'Call',
                              text: o.phone!,
                              accent: accent,
                              muted: muted,
                              onTap: () =>
                                  launchUrl(Uri.parse('tel:${o.phone}')),
                            ),
                        ],
                      ),
                    ),
                    // Specialists strip
                    if (o.workers.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text(
                        'Specialists',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 86,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: o.workers.length,
                          separatorBuilder: (c, i) => const SizedBox(width: 10),
                          itemBuilder: (context, i) {
                            final w = o.workers[i];
                            final photo = ApiConfig.resolveMediaUrl(w.photoUrl);
                            return Container(
                              width: 175,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: border),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: accent.withValues(
                                      alpha: 0.14,
                                    ),
                                    backgroundImage: photo.isNotEmpty
                                        ? CachedNetworkImageProvider(photo)
                                        : null,
                                    child: photo.isEmpty
                                        ? Icon(
                                            LucideIcons.user,
                                            size: 18,
                                            color: accent,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          w.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          w.title ?? 'Specialist',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Text(
                      'Services Menu',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    if (o.services.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: border),
                        ),
                        child: Text(
                          'No services listed yet.',
                          style: TextStyle(color: muted, fontSize: 13.5),
                        ),
                      )
                    else
                      ...o.services.map(
                        (s) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    if (s.description != null &&
                                        s.description!.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 3),
                                        child: Text(
                                          s.description!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Text(
                                          s.priceLabel,
                                          style: TextStyle(
                                            color: accent,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          ' · ${s.durationMinutes} mins',
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              AppButton(
                                label: 'Book',
                                expanded: false,
                                height: 40,
                                variant: AppButtonVariant.secondary,
                                onPressed: () => context.push(
                                  '/org/${o.id}/book?service=${s.id}',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        decoration: BoxDecoration(
          color: surface,
          border: Border(top: BorderSide(color: border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: AppButton(
                  label: 'Message',
                  variant: AppButtonVariant.secondary,
                  icon: LucideIcons.messageCircle,
                  loading: _startingChat,
                  onPressed: _startChat,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: AppButton(
                  label: 'Book',
                  icon: LucideIcons.calendarCheck,
                  onPressed: () => context.push('/org/${o.id}/book'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String text;
  final Color accent;
  final Color muted;
  final VoidCallback? onTap;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.text,
    required this.accent,
    required this.muted,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(icon, size: 17, color: accent),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5))),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
            const SizedBox(width: 2),
            Icon(LucideIcons.chevronRight, size: 15, color: muted),
          ],
        ),
      ),
    );
  }
}
