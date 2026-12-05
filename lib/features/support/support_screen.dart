import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/services/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _endpoint = '/contact/';

  late final TextEditingController _name;
  late final TextEditingController _email;
  final _subject = TextEditingController(text: 'App Support Request');
  final _msg = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _email = TextEditingController(text: user?.email ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _subject.dispose();
    _msg.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    final subject = _subject.text.trim();
    final text = _msg.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    if (name.isEmpty || email.isEmpty || text.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Please fill in your name, email, and message.'),
        ),
      );
      return;
    }

    final api = context.read<ApiClient>();
    setState(() => _sending = true);
    try {
      await api.dio.post(
        _endpoint,
        data: {
          'name': name,
          'email': email,
          'subject': subject.isEmpty ? 'App Support Request' : subject,
          'message': text,
        },
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      _msg.clear();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Message sent. We will reply within 24 hours.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ApiClient.extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;

    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [AppColors.darkSurface, AppColors.darkElevated]
                    : [AppColors.navy, const Color(0xFF16435E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: isDark ? Border.all(color: border) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      LucideIcons.messageCircle,
                      color: isDark
                          ? AppColors.tealBright
                          : const Color(0xFF99F6E4),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'WE ARE HERE TO HELP',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: isDark
                            ? AppColors.tealBright
                            : const Color(0xFF99F6E4),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Contact QueueLess Support',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tell us what happened and our team will respond within 24 hours.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                AppTextField(
                  controller: _name,
                  label: 'Your name',
                  hint: 'Full name',
                  prefix: Icon(LucideIcons.user, size: 18, color: accent),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _email,
                  label: 'Email',
                  hint: 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  prefix: Icon(LucideIcons.mail, size: 18, color: accent),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _subject,
                  label: 'Subject',
                  hint: 'What is this about?',
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _msg,
                  label: 'Message',
                  hint: 'Describe how we can help…',
                  maxLines: 5,
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: 'Send Message',
                  icon: LucideIcons.send,
                  loading: _sending,
                  onPressed: _send,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
