import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/services/api_client.dart';
import '../../core/services/app_state.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';

class CreateOrganizationScreen extends StatefulWidget {
  const CreateOrganizationScreen({super.key});

  @override
  State<CreateOrganizationScreen> createState() =>
      _CreateOrganizationScreenState();
}

class _CreateOrganizationScreenState extends State<CreateOrganizationScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController(text: 'Lagos');
  final _state = TextEditingController(text: 'Lagos');
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _workerFee = TextEditingController(text: '0');

  List<Map<String, dynamic>> _categories = [];
  String? _categoryId;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    _email.text = user?.email ?? '';
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await DataService(
        context.read<ApiClient>(),
      ).fetchCategories();
      if (!mounted) return;
      setState(() {
        _categories = cats;
        if (cats.isNotEmpty) {
          _categoryId = '${cats.first['id']}';
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _city.dispose();
    _state.dispose();
    _phone.dispose();
    _email.dispose();
    _workerFee.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    final address = _address.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    if (name.isEmpty || address.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Please enter your business name and street address.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final appState = context.read<AppState>();
      final fee = num.tryParse(_workerFee.text.trim()) ?? 0;

      final created = await DataService(context.read<ApiClient>())
          .createOrganization({
            'name': name,
            if (_categoryId != null)
              'category_id': int.tryParse(_categoryId!) ?? _categoryId,
            'description': _description.text.trim(),
            'address': address,
            'city': _city.text.trim().isEmpty ? 'Lagos' : _city.text.trim(),
            'state': _state.text.trim().isEmpty ? 'Lagos' : _state.text.trim(),
            'phone': _phone.text.trim(),
            'email': _email.text.trim(),
            'worker_selection_fee': fee < 0 ? 0 : fee,
          });

      await appState.refreshProfile();
      await appState.setWorkspace('org:${created['id']}');

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      messenger.showSnackBar(
        SnackBar(
          content: Text('$name created! Switched to business workspace.'),
        ),
      );
      context.go('/org-dashboard');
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
      appBar: AppBar(title: const Text('Create Organization')),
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
                Text(
                  'LAUNCH YOUR BUSINESS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: isDark
                        ? AppColors.tealBright
                        : const Color(0xFF99F6E4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Accept Bookings & Queues',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Your organization gets its own workspace, booking calendar, and customer messenger.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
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
                AppTextField(
                  controller: _name,
                  label: 'Organization Name',
                  hint: 'e.g. Glow Studio Lagos',
                  prefix: Icon(LucideIcons.building2, size: 18, color: accent),
                ),
                if (_categories.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  const Text(
                    'Category',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _categoryId,
                    isExpanded: true,
                    items: _categories
                        .map(
                          (c) => DropdownMenuItem(
                            value: '${c['id']}',
                            child: Text('${c['name'] ?? ''}'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _categoryId = v),
                  ),
                ],
                const SizedBox(height: 14),
                AppTextField(
                  controller: _description,
                  label: 'Description',
                  hint: 'Tell customers what you offer…',
                  maxLines: 3,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _address,
                  label: 'Street Address',
                  hint: '14 Admiralty Way, Lekki Phase 1',
                  prefix: Icon(LucideIcons.mapPin, size: 18, color: accent),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(controller: _city, label: 'City'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppTextField(controller: _state, label: 'State'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _phone,
                  label: 'Business Phone',
                  hint: '+234 800 000 0000',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _email,
                  label: 'Business Email',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _workerFee,
                  label: 'Specialist Choice Fee (₦)',
                  hint: '0 for free, or extra fee to pick a specific worker',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 22),
                AppButton(
                  label: 'Create Organization',
                  icon: LucideIcons.sparkles,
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
