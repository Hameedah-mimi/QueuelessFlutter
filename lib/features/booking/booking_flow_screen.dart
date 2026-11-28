import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/models/organization_model.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/loading_view.dart';

class BookingFlowScreen extends StatefulWidget {
  final String orgId;
  final String? serviceId;
  const BookingFlowScreen({super.key, required this.orgId, this.serviceId});

  @override
  State<BookingFlowScreen> createState() => _BookingFlowScreenState();
}

class _BookingFlowScreenState extends State<BookingFlowScreen> {
  int step = 0;
  OrganizationModel? org;
  ServiceModel? selectedService;
  WorkerModel? selectedWorker;
  DateTime? selectedDate;

  // Available start times for the chosen day, as returned by the backend.
  DateTime? selectedSlot;
  List<DateTime> slots = [];
  bool slotsLoading = false;
  String? slotsError;
  int _slotRequest = 0;

  bool loading = true;
  bool submitting = false;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final o = await DataService(
        context.read<ApiClient>(),
      ).fetchOrganization(widget.orgId);
      ServiceModel? svc;
      if (widget.serviceId != null) {
        for (final s in o.services) {
          if (s.id == widget.serviceId) svc = s;
        }
      }
      if (!mounted) return;
      setState(() {
        org = o;
        selectedService =
            svc ?? (o.services.isNotEmpty ? o.services.first : null);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = ApiClient.extractError(e);
        loading = false;
      });
    }
  }

  /// Asks the backend which times are free for the chosen service, worker
  /// and day. Expected response: {"slots": ["2026-11-23T09:00:00Z", ...]}
  Future<void> _loadSlots() async {
    final date = selectedDate;
    final service = selectedService;
    if (date == null || service == null) return;

    final api = context.read<ApiClient>();
    final request = ++_slotRequest;
    setState(() {
      slotsLoading = true;
      slotsError = null;
      slots = [];
      selectedSlot = null;
    });

    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');

    try {
      final res = await api.dio.get(
        '/organizations/${widget.orgId}/availability/',
        queryParameters: {
          'service': service.id,
          'date': '${date.year}-$mm-$dd',
          if (selectedWorker != null) 'worker': selectedWorker!.id,
        },
      );
      final data = res.data;
      final raw = data is Map ? (data['slots'] ?? []) : data;
      final parsed = <DateTime>[];
      if (raw is List) {
        for (final s in raw) {
          final t = DateTime.tryParse(s.toString());
          if (t != null) parsed.add(t.toLocal());
        }
      }
      parsed.sort();
      // Ignore this answer if the person already picked a different day.
      if (!mounted || request != _slotRequest) return;
      setState(() {
        slots = parsed;
        slotsLoading = false;
      });
    } catch (e) {
      if (!mounted || request != _slotRequest) return;
      setState(() {
        slotsError = ApiClient.extractError(e);
        slotsLoading = false;
      });
    }
  }

  String _fmt(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
  }

  Future<void> _confirm() async {
    if (selectedService == null || selectedSlot == null) {
      return;
    }
    setState(() => submitting = true);
    try {
      await DataService(context.read<ApiClient>()).createAppointment({
        'organization': widget.orgId,
        'service': selectedService!.id,
        if (selectedWorker != null) 'worker': selectedWorker!.id,
        'scheduled_at': selectedSlot!.toUtc().toIso8601String(),
        'pay_at_venue': true,
      });
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        step = 3;
        submitting = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(ApiClient.extractError(e))));
    }
  }

  Widget _timeSection() {
    if (selectedDate == null) {
      return const Text(
        'Pick a day to see available times.',
        style: TextStyle(color: AppColors.mutedText),
      );
    }
    if (slotsLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (slotsError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(slotsError!),
          TextButton(onPressed: _loadSlots, child: const Text('Try again')),
        ],
      );
    }
    if (slots.isEmpty) {
      return const Text(
        'No times available on this day. Try another day.',
        style: TextStyle(color: AppColors.mutedText),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: slots.map((t) {
        final sel = selectedSlot == t;
        return ChoiceChip(
          label: Text(_fmt(t)),
          selected: sel,
          onSelected: (_) => setState(() => selectedSlot = t),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (loading) {
      return const Scaffold(body: LoadingView());
    }
    if (error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(error!)),
      );
    }

    final workers = org?.workers ?? [];
    final services = org?.services ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          step == 0
              ? 'Service & worker'
              : step == 1
              ? 'Date & time'
              : step == 2
              ? 'Summary'
              : 'Confirmed',
        ),
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () {
            if (step == 0 || step == 3) {
              context.pop();
            } else {
              setState(() => step--);
            }
          },
        ),
      ),
      body: Column(
        children: [
          if (step < 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: List.generate(3, (i) {
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: i <= step
                            ? (isDark ? AppColors.tealBright : AppColors.teal)
                            : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.border),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),
          Expanded(
            child: step == 0
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'Service',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ...services.map((s) {
                        final sel = selectedService?.id == s.id;
                        return ListTile(
                          title: Text(s.name),
                          subtitle: Text(
                            '${s.priceLabel} · ${s.durationMinutes} mins',
                          ),
                          selected: sel,
                          onTap: () => setState(() => selectedService = s),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: sel
                                  ? AppColors.teal
                                  : (isDark
                                        ? AppColors.darkBorder
                                        : AppColors.border),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 16),
                      const Text(
                        'Worker (optional)',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      ...workers.map((w) {
                        final sel = selectedWorker?.id == w.id;
                        return ListTile(
                          title: Text(w.name),
                          subtitle: Text(w.title ?? ''),
                          selected: sel,
                          onTap: () => setState(() => selectedWorker = w),
                        );
                      }),
                      const SizedBox(height: 20),
                      AppButton(
                        label: 'Next',
                        onPressed: selectedService == null
                            ? null
                            : () {
                                setState(() => step = 1);
                                // Service or worker may have changed, so refresh times.
                                _loadSlots();
                              },
                      ),
                    ],
                  )
                : step == 1
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text(
                        'Pick a day',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 48,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: 14,
                          itemBuilder: (context, i) {
                            final day = DateTime.now().add(Duration(days: i));
                            final sel =
                                selectedDate != null &&
                                selectedDate!.year == day.year &&
                                selectedDate!.month == day.month &&
                                selectedDate!.day == day.day;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text('${day.day}/${day.month}'),
                                selected: sel,
                                onSelected: (_) {
                                  setState(() => selectedDate = day);
                                  _loadSlots();
                                },
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Time',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      _timeSection(),
                      const SizedBox(height: 28),
                      AppButton(
                        label: 'Next',
                        onPressed: selectedDate == null || selectedSlot == null
                            ? null
                            : () => setState(() => step = 2),
                      ),
                    ],
                  )
                : step == 2
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface
                                : AppColors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.border,
                            ),
                          ),
                          child: Column(
                            children: [
                              _row('Organization', org?.name ?? ''),
                              _row('Service', selectedService?.name ?? ''),
                              if (selectedWorker != null)
                                _row('Worker', selectedWorker!.name),
                              _row(
                                'When',
                                selectedSlot == null
                                    ? ''
                                    : '${selectedSlot!.day}/${selectedSlot!.month} · ${_fmt(selectedSlot!)}',
                              ),
                              const Divider(height: 24),
                              _row(
                                'Total',
                                selectedService?.priceLabel ?? '',
                                bold: true,
                              ),
                              const Text(
                                'Pay at venue · ₦0 booking fee',
                                style: TextStyle(
                                  color: AppColors.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        AppButton(
                          label: 'Confirm booking',
                          loading: submitting,
                          onPressed: _confirm,
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          LucideIcons.checkCircle,
                          size: 64,
                          color: AppColors.success,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Booking confirmed',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 32),
                        AppButton(
                          label: 'View appointments',
                          onPressed: () => context.go('/appointments'),
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          label: 'Home',
                          variant: AppButtonVariant.secondary,
                          onPressed: () => context.go('/home'),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: AppColors.mutedText)),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
