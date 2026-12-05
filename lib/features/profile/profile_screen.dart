import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/config/api_config.dart';
import '../../core/services/api_client.dart';
import '../../core/services/app_state.dart';
import '../../core/services/auth_services.dart';
import '../../core/theme/app_colors.dart';
import '../home/shell_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;

  Future<void> _pickAvatar() async {
    final authService = context.read<AuthService>();
    final appState = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    final picker = ImagePicker();

    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final multipart = await MultipartFile.fromFile(
        file.path,
        filename: file.name,
      );
      final user = await authService.updateProfile(avatar: multipart);
      if (!mounted) return;
      await appState.setUser(user);
      if (!mounted) return;
      HapticFeedback.lightImpact();
      messenger.showSnackBar(
        const SnackBar(content: Text('Profile picture updated')),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ApiClient.extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _confirmSignOut(AppState state) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to sign in again to access your bookings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Log out',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    await state.signOut();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final buttonBg = isDark ? AppColors.darkPrimary : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;
    final avatarUrl = ApiConfig.resolveMediaUrl(user?.avatarUrl);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'Open menu',
          onPressed: () => ShellScreen.openDrawer(context),
        ),
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.settings),
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          // Profile Hero Card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                Stack(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: 0.35),
                          width: 2,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 44,
                        backgroundColor: accent.withValues(alpha: 0.14),
                        backgroundImage: avatarUrl.isNotEmpty
                            ? CachedNetworkImageProvider(avatarUrl)
                            : null,
                        child: avatarUrl.isEmpty
                            ? Text(
                                (user?.firstName.isNotEmpty == true)
                                    ? user!.firstName[0].toUpperCase()
                                    : '?',
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: accent,
                                ),
                              )
                            : null,
                      ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Material(
                        color: buttonBg,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _uploading ? null : _pickAvatar,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: surface, width: 2),
                            ),
                            child: _uploading
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    LucideIcons.camera,
                                    size: 15,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  user?.fullName ?? 'User',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  user?.email ?? '',
                  style: TextStyle(color: muted, fontSize: 13.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'WORKSPACE',
              style: TextStyle(
                color: muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.user,
                  title: 'Personal Mode',
                  selected: state.isPersonalMode,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    state.setWorkspace('personal');
                  },
                ),
                if (user?.organizations.isNotEmpty == true)
                  for (final org in user!.organizations) ...[
                    Divider(color: border, height: 1),
                    _tile(
                      accent: accent,
                      muted: muted,
                      icon: LucideIcons.building2,
                      title: org.name,
                      selected: state.workspace == 'org:${org.id}',
                      onTap: () {
                        HapticFeedback.selectionClick();
                        state.setWorkspace('org:${org.id}');
                        context.push('/org-dashboard');
                      },
                    ),
                  ],
                if (user?.isWorker == true) ...[
                  Divider(color: border, height: 1),
                  _tile(
                    accent: accent,
                    muted: muted,
                    icon: LucideIcons.briefcase,
                    title: 'Specialist Mode',
                    selected: state.isWorkerMode,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      state.setWorkspace('worker');
                      context.push('/worker-dashboard');
                    },
                  ),
                ],
                Divider(color: border, height: 1),
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.plusCircle,
                  title: 'Create New Organization',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/create-organization');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'ACCOUNT',
              style: TextStyle(
                color: muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.settings,
                  title: 'Settings',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/settings');
                  },
                ),
                Divider(color: border, height: 1),
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.bell,
                  title: 'Notifications',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/notifications');
                  },
                ),
                Divider(color: border, height: 1),
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.shieldAlert,
                  title: 'Report User or Business',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/report');
                  },
                ),
                Divider(color: border, height: 1),
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.helpCircle,
                  title: 'Help & Support',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/support');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              'ACCOUNT',
              style: TextStyle(
                color: muted,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.settings,
                  title: 'Settings',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/settings');
                  },
                ),
                Divider(color: border, height: 1),
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.bell,
                  title: 'Notifications',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/notifications');
                  },
                ),
                Divider(color: border, height: 1),
                _tile(
                  accent: accent,
                  muted: muted,
                  icon: LucideIcons.helpCircle,
                  title: 'Help & Support',
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push('/support');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: ListTile(
              leading: const Icon(LucideIcons.logOut, color: AppColors.error),
              title: const Text(
                'Log out',
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              onTap: () => _confirmSignOut(state),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required Color accent,
    required Color muted,
    required IconData icon,
    required String title,
    VoidCallback? onTap,
    bool selected = false,
  }) {
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: (selected ? accent : muted).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: selected ? accent : muted),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          fontSize: 14.5,
          color: selected ? accent : null,
        ),
      ),
      trailing: Icon(
        selected ? LucideIcons.check : LucideIcons.chevronRight,
        size: 18,
        color: selected ? accent : muted,
      ),
      onTap: onTap,
    );
  }
}
