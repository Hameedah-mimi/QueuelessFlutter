import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_logo.dart';
import '../queue/queue_mini_bar.dart';

class ShellScreen extends StatefulWidget {
  final Widget child;
  const ShellScreen({super.key, required this.child});

  static void openDrawer(BuildContext context) {
    context.findAncestorStateOfType<_ShellScreenState>()?.openDrawer();
  }

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  void openDrawer() {
    HapticFeedback.lightImpact();
    _scaffoldKey.currentState?.openDrawer();
  }

  int _index(String loc) {
    if (loc.startsWith('/explore')) return 1;
    if (loc.startsWith('/appointments')) return 2;
    if (loc.startsWith('/messages')) return 3;
    if (loc.startsWith('/profile')) return 4;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final idx = _index(loc);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final state = context.watch<AppState>();

    return Scaffold(
      key: _scaffoldKey,
      drawer: _AppDrawer(currentLocation: loc, state: state),
      body: Column(
        children: [
          Expanded(child: widget.child),
          const QueueMiniBar(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : AppColors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: LucideIcons.home,
                  label: 'Home',
                  selected: idx == 0,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go('/home');
                  },
                ),
                _NavItem(
                  icon: LucideIcons.search,
                  label: 'Explore',
                  selected: idx == 1,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go('/explore');
                  },
                ),
                _NavItem(
                  icon: LucideIcons.calendar,
                  label: 'Bookings',
                  selected: idx == 2,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go('/appointments');
                  },
                ),
                _NavItem(
                  icon: LucideIcons.messageCircle,
                  label: 'Messages',
                  selected: idx == 3,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go('/messages');
                  },
                ),
                _NavItem(
                  icon: LucideIcons.user,
                  label: 'Profile',
                  selected: idx == 4,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.go('/profile');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final String currentLocation;
  final AppState state;

  const _AppDrawer({required this.currentLocation, required this.state});

  void _go(BuildContext context, String route, {bool push = false}) {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop();
    if (push) {
      context.push(route);
    } else {
      context.go(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final firstName = state.user?.firstName ?? 'there';

    final workspaceLabel = state.isOrgMode
        ? 'Organization Mode'
        : state.isWorkerMode
        ? 'Specialist Mode'
        : 'Personal Mode';

    return Drawer(
      backgroundColor: isDark ? AppColors.darkBg : AppColors.lightBg,
      surfaceTintColor: Colors.transparent,
      width: 296,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppLogo(size: 30),
                      const Spacer(),
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: muted, size: 22),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              firstName.isNotEmpty
                                  ? firstName[0].toUpperCase()
                                  : 'Q',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hi, $firstName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                workspaceLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: border, height: 1),
            // Navigation list
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                children: [
                  _DrawerItem(
                    icon: LucideIcons.home,
                    label: 'Home',
                    selected: currentLocation == '/home',
                    onTap: () => _go(context, '/home'),
                  ),
                  _DrawerItem(
                    icon: LucideIcons.search,
                    label: 'Explore Services',
                    selected: currentLocation.startsWith('/explore'),
                    onTap: () => _go(context, '/explore'),
                  ),
                  _DrawerItem(
                    icon: LucideIcons.radio,
                    label: 'Live Queue',
                    selected: currentLocation == '/queue',
                    hasBadge: state.activeQueueTicket != null,
                    onTap: () => _go(context, '/queue', push: true),
                  ),
                  _DrawerItem(
                    icon: LucideIcons.calendar,
                    label: 'My Bookings',
                    selected: currentLocation.startsWith('/appointments'),
                    onTap: () => _go(context, '/appointments'),
                  ),
                  _DrawerItem(
                    icon: LucideIcons.messageCircle,
                    label: 'Messages',
                    selected: currentLocation.startsWith('/messages'),
                    onTap: () => _go(context, '/messages'),
                  ),
                  _DrawerItem(
                    icon: LucideIcons.bell,
                    label: 'Notifications',
                    selected: currentLocation == '/notifications',
                    onTap: () => _go(context, '/notifications', push: true),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Divider(color: border, height: 1),
                  ),
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    selected: currentLocation == '/settings',
                    onTap: () => _go(context, '/settings', push: true),
                  ),
                  _DrawerItem(
                    icon: Icons.support_agent_outlined,
                    label: 'Support & Help',
                    selected: currentLocation == '/support',
                    onTap: () => _go(context, '/support', push: true),
                  ),
                  _DrawerItem(
                    icon: LucideIcons.user,
                    label: 'Profile & Workspaces',
                    selected: currentLocation.startsWith('/profile'),
                    onTap: () => _go(context, '/profile'),
                  ),
                  if (state.isOrgMode)
                    _DrawerItem(
                      icon: LucideIcons.building2,
                      label: 'Organization Dashboard',
                      selected: currentLocation == '/org-dashboard',
                      onTap: () => _go(context, '/org-dashboard', push: true),
                    ),
                  if (state.isWorkerMode)
                    _DrawerItem(
                      icon: LucideIcons.calendarCheck,
                      label: 'Specialist Dashboard',
                      selected: currentLocation == '/worker-dashboard',
                      onTap: () =>
                          _go(context, '/worker-dashboard', push: true),
                    ),
                  _DrawerItem(
                    icon: LucideIcons.shieldAlert,
                    label: 'Report Issue',
                    selected: currentLocation == '/report',
                    onTap: () => _go(context, '/report', push: true),
                  ),
                  _DrawerItem(
                    icon: LucideIcons.plusCircle,
                    label: 'Create Organization',
                    selected: currentLocation == '/create-organization',
                    onTap: () =>
                        _go(context, '/create-organization', push: true),
                  ),
                ],
              ),
            ),
            // Quick Theme Toggle + Sign Out
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: border)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        isDark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        size: 18,
                        color: muted,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Dark Mode',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: isDark,
                        activeTrackColor: accent,
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          state.setThemeMode(
                            val ? ThemeMode.dark : ThemeMode.light,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () async {
                        HapticFeedback.lightImpact();
                        Navigator.of(context).pop();
                        await state.signOut();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.logout_rounded,
                              size: 18,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Sign out',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool hasBadge;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.hasBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final fg = selected
        ? accent
        : (isDark ? AppColors.lightText : AppColors.darkText);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? accent.withValues(alpha: isDark ? 0.14 : 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 19, color: fg),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ),
                if (hasBadge)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;
    final color = selected ? accent : muted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: isDark ? 0.14 : 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: selected ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(icon, size: 21, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
