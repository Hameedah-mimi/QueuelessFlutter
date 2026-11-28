import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  // Change this if your Django route for support requests is different.
  static const _endpoint = '/support/tickets/';

  final _msg = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _msg.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _msg.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    if (text.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please write a message first.')),
      );
      return;
    }

    final api = context.read<ApiClient>();
    setState(() => _sending = true);
    try {
      await api.dio.post(
        _endpoint,
        data: {'subject': 'App support request', 'message': text},
      );
      if (!mounted) return;
      _msg.clear();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Message sent. We will reply within 24 hours.'),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(ApiClient.extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & support')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Contact us',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'Describe your issue and our team will respond within 24 hours.',
            style: TextStyle(color: AppColors.mutedText),
          ),
          const SizedBox(height: 20),
          AppTextField(
            controller: _msg,
            label: 'Message',
            hint: 'How can we help?',
            maxLines: 5,
          ),
          const SizedBox(height: 20),
          AppButton(
            label: 'Send message',
            icon: LucideIcons.send,
            loading: _sending,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}
