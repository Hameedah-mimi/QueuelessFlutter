import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/config/api_config.dart';
import '../../core/models/organization_model.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/shimmer_card.dart';
import '../../core/widgets/status_badge.dart';
import '../home/shell_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _query = TextEditingController();
  bool _openOnly = false;
  String _selectedCategory = 'All';
  bool _loading = true;
  String? _error;
  List<OrganizationModel> _items = [];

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
      final data = DataService(context.read<ApiClient>());
      final list = await data.fetchOrganizations(
        search: _query.text.trim().isEmpty ? null : _query.text.trim(),
        openNow: _openOnly ? true : null,
      );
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
        _items = [];
      });
    }
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    final categories = <String>{
      'All',
      ..._items.map((e) => e.category?.trim() ?? '').where((c) => c.isNotEmpty),
    }.toList();

    final visible = _selectedCategory == 'All'
        ? _items
        : _items.where((o) => o.category == _selectedCategory).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Open menu',
          onPressed: () => ShellScreen.openDrawer(context),
        ),
        title: const Text('Explore Businesses'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _query,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _load(),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search clinics, salons, services…',
                      prefixIcon: Icon(
                        LucideIcons.search,
                        size: 18,
                        color: muted,
                      ),
                      suffixIcon: _query.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: muted,
                              ),
                              onPressed: () {
                                _query.clear();
                                _load();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                InkWell(
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    final v = await showModalBottomSheet<bool>(
                      context: context,
                      builder: (ctx) {
                        var open = _openOnly;
                        return StatefulBuilder(
                          builder: (ctx, setModal) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(
                                24,
                                20,
                                24,
                                32,
                              ),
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
                                  const SizedBox(height: 18),
                                  Text(
                                    'Filter Venues',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 8),
                                  SwitchListTile.adaptive(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text(
                                      'Open now only',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Text(
                                      'Hide venues currently closed',
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                    value: open,
                                    activeTrackColor: accent,
                                    onChanged: (x) => setModal(() => open = x),
                                  ),
                                  const SizedBox(height: 16),
                                  AppButton(
                                    label: 'Apply Filters',
                                    onPressed: () => Navigator.pop(ctx, open),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                    if (v != null) {
                      setState(() => _openOnly = v);
                      _load();
                    }
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: _openOnly
                          ? accent.withValues(alpha: isDark ? 0.18 : 0.12)
                          : surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _openOnly ? accent : border),
                    ),
                    child: Icon(
                      LucideIcons.slidersHorizontal,
                      size: 19,
                      color: _openOnly ? accent : muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (categories.length > 1)
            SizedBox(
              height: 38,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: categories.length,
                separatorBuilder: (c, i) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final cat = categories[i];
                  final active = cat == _selectedCategory;
                  return InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedCategory = cat);
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? (isDark ? AppColors.darkPrimary : AppColors.navy)
                            : surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: active ? Colors.transparent : border,
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: active ? Colors.white : muted,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                Text(
                  _loading
                      ? 'Searching venues…'
                      : '${visible.length} ${visible.length == 1 ? 'venue' : 'venues'} available',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                if (_openOnly)
                  Text(
                    'Open now',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              color: accent,
              child: _loading
                  ? const ShimmerList(count: 5, itemHeight: 102)
                  : _error != null
                  ? ListView(
                      children: [
                        const SizedBox(height: 80),
                        EmptyState(
                          icon: LucideIcons.wifiOff,
                          title: 'Could not load venues',
                          subtitle: _error,
                          actionLabel: 'Retry',
                          onAction: _load,
                        ),
                      ],
                    )
                  : visible.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 80),
                        EmptyState(
                          icon: LucideIcons.search,
                          title: 'No organizations found',
                          subtitle:
                              'Try clearing your search or category filter.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: visible.length,
                      separatorBuilder: (c, i) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final o = visible[i];
                        final img = ApiConfig.resolveMediaUrl(
                          o.image ?? o.coverUrl ?? o.logoUrl,
                        );
                        return TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.0, end: 1.0),
                          duration: Duration(
                            milliseconds: 260 + (i.clamp(0, 6) * 55),
                          ),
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
                              context.push('/org/${o.id}');
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: border),
                              ),
                              child: Row(
                                children: [
                                  Hero(
                                    tag: 'org-cover-${o.id}',
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: img.isEmpty
                                          ? Container(
                                              width: 82,
                                              height: 82,
                                              color: accent.withValues(
                                                alpha: 0.12,
                                              ),
                                              child: Icon(
                                                LucideIcons.building2,
                                                color: accent,
                                              ),
                                            )
                                          : CachedNetworkImage(
                                              imageUrl: img,
                                              width: 82,
                                              height: 82,
                                              fit: BoxFit.cover,
                                              placeholder: (c, u) => Container(
                                                width: 82,
                                                height: 82,
                                                color: isDark
                                                    ? AppColors.darkNavy
                                                    : AppColors.lightTeal,
                                              ),
                                              errorWidget: (c, u, e) =>
                                                  Container(
                                                    width: 82,
                                                    height: 82,
                                                    color: accent.withValues(
                                                      alpha: 0.12,
                                                    ),
                                                    child: Icon(
                                                      LucideIcons.building2,
                                                      color: accent,
                                                    ),
                                                  ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (o.category != null &&
                                            o.category!.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 2,
                                            ),
                                            child: Text(
                                              o.category!.toUpperCase(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.6,
                                                color: accent,
                                              ),
                                            ),
                                          ),
                                        Text(
                                          o.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        if (o.locationLabel.isNotEmpty)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 3,
                                            ),
                                            child: Text(
                                              o.locationLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: muted,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                          ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            const Icon(
                                              LucideIcons.star,
                                              size: 13,
                                              color: AppColors.warning,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              o.rating.toStringAsFixed(1),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                            if (o.distanceKm != null)
                                              Text(
                                                ' · ${o.distanceKm!.toStringAsFixed(1)} km',
                                                style: TextStyle(
                                                  color: muted,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            const Spacer(),
                                            StatusBadge(
                                              label: o.isOpen
                                                  ? 'Open'
                                                  : 'Closed',
                                              color: o.isOpen
                                                  ? AppColors.success
                                                  : AppColors.mutedText,
                                            ),
                                          ],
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
          ),
        ],
      ),
    );
  }
}
