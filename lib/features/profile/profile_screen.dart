import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/config/api_config.dart';
import '../../core/services/app_state.dart';
import '../../core/services/auth_services.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';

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
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (file == null) return;

    if (!mounted) return;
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile picture updated')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final avatarUrl = ApiConfig.resolveMediaUrl(user?.avatarUrl);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor: isDark
                          ? AppColors.darkNavy2
                          : AppColors.lightTeal,
                      backgroundImage: avatarUrl.isNotEmpty
                          ? NetworkImage(avatarUrl)
                          : null,
                      child: avatarUrl.isEmpty
                          ? Text(
                              (user?.firstName.isNotEmpty == true)
                                  ? user!.firstName[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            )
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Material(
                        color: isDark ? AppColors.tealBright : AppColors.teal,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _uploading ? null : _pickAvatar,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: _uploading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    LucideIcons.camera,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  user?.fullName ?? 'User',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  user?.email ?? '',
                  style: const TextStyle(color: AppColors.mutedText),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Workspace',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _tile(
            context,
            isDark,
            icon: LucideIcons.user,
            title: 'Personal',
            selected: state.isPersonalMode,
            onTap: () => state.setWorkspace('personal'),
          ),
          if (user?.hasOrganizations == true)
            _tile(
              context,
              isDark,
              icon: LucideIcons.building2,
              title: user!.organizations.isNotEmpty
                  ? user.organizations.first.name
                  : 'Organization',
              selected: state.isOrgMode,
              onTap: () {
                final id = user.organizations.isNotEmpty
                    ? user.organizations.first.id
                    : '1';
                state.setWorkspace('org:$id');
                context.push('/org-dashboard');
              },
            ),
          if (user?.isWorker == true)
            _tile(
              context,
              isDark,
              icon: LucideIcons.briefcase,
              title: 'Specialist mode',
              selected: state.isWorkerMode,
              onTap: () {
                state.setWorkspace('worker');
                context.push('/worker-dashboard');
              },
            ),
          _tile(
            context,
            isDark,
            icon: LucideIcons.plusCircle,
            title: 'Create your organization',
            onTap: () => context.push('/org-dashboard'),
          ),
          const SizedBox(height: 20),
          Text(
            'Account',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _tile(
            context,
            isDark,
            icon: LucideIcons.settings,
            title: 'Settings',
            onTap: () => context.push('/settings'),
          ),
          _tile(
            context,
            isDark,
            icon: LucideIcons.bell,
            title: 'Notifications',
            onTap: () => context.push('/notifications'),
          ),
          _tile(
            context,
            isDark,
            icon: LucideIcons.helpCircle,
            title: 'Help & support',
            onTap: () => context.push('/support'),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(LucideIcons.logOut, color: AppColors.error),
            title: const Text(
              'Log out',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () async {
              await state.signOut();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    bool isDark, {
    required IconData icon,
    required String title,
    VoidCallback? onTap,
    bool selected = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: selected
            ? (isDark
                  ? AppColors.tealBright.withValues(alpha: 0.12)
                  : AppColors.lightTeal)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          size: 20,
          color: selected
              ? (isDark ? AppColors.tealBright : AppColors.teal)
              : AppColors.mutedText,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 15,
          ),
        ),
        trailing: selected
            ? Icon(
                LucideIcons.check,
                size: 18,
                color: isDark ? AppColors.tealBright : AppColors.teal,
              )
            : const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.mutedText,
              ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
