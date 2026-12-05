import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';

class ReportScreen extends StatefulWidget {
  final String? initialType;
  final String? initialTargetId;
  final String? initialTargetName;

  const ReportScreen({
    super.key,
    this.initialType,
    this.initialTargetId,
    this.initialTargetName,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  static const _reasons = [
    'Harassment or abusive behaviour',
    'Fraud, scam or misleading information',
    'Fake organization or impersonation',
    'Unsafe or inappropriate service',
    'Spam or suspicious activity',
    'Other',
  ];

  late String _targetType;
  late final TextEditingController _targetId;
  late final TextEditingController _targetName;
  late final TextEditingController _details;
  String _reason = _reasons.first;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _targetType = widget.initialType == 'user' ? 'user' : 'organization';
    _targetId = TextEditingController(text: widget.initialTargetId ?? '');
    _targetName = TextEditingController(text: widget.initialTargetName ?? '');
    _details = TextEditingController();
  }

  @override
  void dispose() {
    _targetId.dispose();
    _targetName.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final idText = _targetId.text.trim();
    final detailsText = _details.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    if (idText.isEmpty || detailsText.length < 15) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Enter the ID/link and share at least 15 characters explaining what happened.',
          ),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await context.read<ApiClient>().dio.post(
        '/reports/',
        data: {
          'target_type': _targetType,
          'target_id': idText,
          'target_name': _targetName.text.trim(),
          'reason': _reason,
          'details': detailsText,
        },
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      _details.clear();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Confidential report submitted for review.'),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(ApiClient.extractError(e))),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;

    return Scaffold(
      appBar: AppBar(title: const Text('Report Issue')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.lightTeal,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Icon(LucideIcons.shieldAlert, color: accent, size: 22),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Reports are confidential and go straight to the QueueLess Trust & Safety team.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Who are you reporting?',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('Organization')),
                        selected: _targetType == 'organization',
                        onSelected: (_) =>
                            setState(() => _targetType = 'organization'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ChoiceChip(
                        label: const Center(child: Text('User')),
                        selected: _targetType == 'user',
                        onSelected: (_) => setState(() => _targetType = 'user'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _targetId,
                  label: _targetType == 'user'
                      ? 'User ID or link'
                      : 'Organization ID or link',
                  hint: 'Enter ID or profile link',
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _targetName,
                  label: 'Name (optional)',
                  hint: 'Name shown on QueueLess',
                ),
                const SizedBox(height: 14),
                const Text(
                  'Reason',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _reason,
                  isExpanded: true,
                  items: _reasons
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _reason = v);
                  },
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _details,
                  label: 'What happened?',
                  hint: 'Share dates, booking references, or details…',
                  maxLines: 5,
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: 'Submit Confidential Report',
                  icon: LucideIcons.send,
                  loading: _submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
