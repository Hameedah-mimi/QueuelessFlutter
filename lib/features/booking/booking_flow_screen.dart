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
import '../../core/widgets/loading_view.dart';
import '../../core/widgets/shimmer_card.dart';

class BookingFlowScreen extends StatefulWidget {
  final String orgId;
  final String? serviceId;
  const BookingFlowScreen({super.key, required this.orgId, this.serviceId});

  @override
  State<BookingFlowScreen> createState() => _BookingFlowScreenState();
}

class _BookingFlowScreenState extends State<BookingFlowScreen> {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  int step = 0;
  OrganizationModel? org;
  ServiceModel? selectedService;
  WorkerModel? selectedWorker;
  DateTime? selectedDate;

  DateTime? selectedSlot;
  List<_SlotOption> slots = [];
  bool slotsLoading = false;
  String? slotsError;
  int _slotRequest = 0;

  final _notesCtrl = TextEditingController();
  bool loading = true;
  bool submitting = false;
  String? error;

  @override
  void initState() {
    super.initState();
    selectedDate = DateTime.now();
    _load();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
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
        '/services/${service.id}/availability/',
        queryParameters: {
          'date': '${date.year}-$mm-$dd',
          if (selectedWorker != null) 'worker': selectedWorker!.id,
        },
      );
      final data = res.data;
      final raw = data is Map ? (data['slots'] ?? []) : data;
      final parsed = <_SlotOption>[];

      if (raw is List) {
        for (final item in raw) {
          if (item is Map) {
            final t = DateTime.tryParse('${item['start'] ?? ''}');
            if (t != null) {
              final ids = (item['worker_ids'] is List)
                  ? List<dynamic>.from(item['worker_ids'] as List)
                  : const [];
              parsed.add(_SlotOption(start: t.toLocal(), workerIds: ids));
            }
          } else {
            final t = DateTime.tryParse(item.toString());
            if (t != null) {
              parsed.add(_SlotOption(start: t.toLocal()));
            }
          }
        }
      }

      parsed.sort((a, b) => a.start.compareTo(b.start));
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

  String _fmtDay(DateTime d) =>
      '${_weekdays[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

  String _naira(int amount) =>
      '₦${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

  Future<void> _confirm() async {
    if (selectedService == null || selectedSlot == null) return;
    setState(() => submitting = true);

    try {
      await DataService(context.read<ApiClient>()).createAppointment({
        'service': int.tryParse(selectedService!.id) ?? selectedService!.id,
        if (selectedWorker != null)
          'worker': int.tryParse(selectedWorker!.id) ?? selectedWorker!.id,
        'start_at': selectedSlot!.toUtc().toIso8601String(),
        if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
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
      _loadSlots();
    }
  }

  Widget _timeSection(
    bool isDark,
    Color accent,
    Color surface,
    Color border,
    Color muted,
  ) {
    if (selectedDate == null) {
      return Text(
        'Pick a day above to see open time slots.',
        style: TextStyle(color: muted),
      );
    }
    if (slotsLoading) {
      return const ShimmerCard(height: 110);
    }
    if (slotsError != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(slotsError!, style: TextStyle(color: muted, fontSize: 13)),
            const SizedBox(height: 8),
            TextButton(onPressed: _loadSlots, child: const Text('Try again')),
          ],
        ),
      );
    }
    if (slots.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            Icon(LucideIcons.clock, size: 28, color: muted),
            const SizedBox(height: 10),
            const Text(
              'No open slots on this day',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'Try another date or pick "Any Available Specialist".',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 12.5),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: slots.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.3,
      ),
      itemBuilder: (context, i) {
        final t = slots[i].start;
        final sel = selectedSlot == t;
        return InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => selectedSlot = t);
          },
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: sel
                  ? (isDark ? AppColors.darkPrimary : AppColors.teal)
                  : surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: sel ? Colors.transparent : border),
            ),
            child: Text(
              _fmt(t),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: sel
                    ? Colors.white
                    : (isDark ? AppColors.lightText : AppColors.darkText),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.tealBright : AppColors.teal;
    final surface = isDark ? AppColors.darkSurface : AppColors.white;
    final border = isDark ? AppColors.darkBorder : AppColors.border;
    final muted = isDark ? AppColors.darkMutedText : AppColors.mutedText;

    if (loading) {
      return const Scaffold(body: LoadingView(message: 'Preparing booking…'));
    }
    if (error != null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyState(
          icon: LucideIcons.wifiOff,
          title: 'Could not load booking',
          subtitle: error,
          actionLabel: 'Retry',
          onAction: _load,
        ),
      );
    }

    final workers = org?.workers ?? [];
    final services = org?.services ?? [];
    final selectionFee = org?.workerSelectionFee ?? 0;
    final appliedWorkerFee = selectedWorker != null ? selectionFee : 0;
    final totalDue = (selectedService?.price ?? 0) + appliedWorkerFee;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          step == 0
              ? 'Service & Specialist'
              : step == 1
              ? 'Date & Time'
              : step == 2
              ? 'Review & Confirm'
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
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: List.generate(3, (i) {
                      final active = i <= step;
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          height: 4,
                          margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                          decoration: BoxDecoration(
                            color: active ? accent : border,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Step ${step + 1} of 3 · ${org?.name ?? ''}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: muted,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              child: step == 0
                  ? ListView(
                      key: const ValueKey('step-0'),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        Text(
                          'Select Service',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        if (services.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: border),
                            ),
                            child: Text(
                              'This business has not added any active services yet.',
                              style: TextStyle(color: muted, fontSize: 13),
                            ),
                          )
                        else
                          ...services.map((s) {
                            final sel = selectedService?.id == s.id;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => selectedService = s);
                                },
                                borderRadius: BorderRadius.circular(18),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.all(15),
                                  decoration: BoxDecoration(
                                    color: sel
                                        ? accent.withValues(
                                            alpha: isDark ? 0.12 : 0.08,
                                          )
                                        : surface,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: sel ? accent : border,
                                      width: sel ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              s.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${s.priceLabel} · ${s.durationMinutes} mins',
                                              style: TextStyle(
                                                color: muted,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: sel
                                              ? accent
                                              : Colors.transparent,
                                          border: Border.all(
                                            color: sel ? accent : border,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: sel
                                            ? const Icon(
                                                Icons.check_rounded,
                                                size: 15,
                                                color: Colors.white,
                                              )
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        const SizedBox(height: 16),
                        Text(
                          'Choose Specialist',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => selectedWorker = null);
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: selectedWorker == null
                                  ? accent.withValues(
                                      alpha: isDark ? 0.12 : 0.08,
                                    )
                                  : surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: selectedWorker == null ? accent : border,
                                width: selectedWorker == null ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: accent.withValues(
                                    alpha: 0.15,
                                  ),
                                  child: Icon(
                                    LucideIcons.users,
                                    size: 18,
                                    color: accent,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Any Available Specialist',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      Text(
                                        'No extra fee · Shows the most open time slots',
                                        style: TextStyle(
                                          color: muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...workers.map((w) {
                          final sel = selectedWorker?.id == w.id;
                          final photo = ApiConfig.resolveMediaUrl(w.photoUrl);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => selectedWorker = w);
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? accent.withValues(
                                          alpha: isDark ? 0.12 : 0.08,
                                        )
                                      : surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: sel ? accent : border,
                                    width: sel ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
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
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            w.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14.5,
                                            ),
                                          ),
                                          if (w.title != null &&
                                              w.title!.isNotEmpty)
                                            Text(
                                              w.title!,
                                              style: TextStyle(
                                                color: muted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          if (selectionFee > 0)
                                            Text(
                                              '+${_naira(selectionFee)} specialist choice fee',
                                              style: TextStyle(
                                                color: accent,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 16),
                        AppButton(
                          label: 'Next: Choose Time',
                          onPressed: selectedService == null
                              ? null
                              : () {
                                  setState(() => step = 1);
                                  _loadSlots();
                                },
                        ),
                      ],
                    )
                  : step == 1
                  ? ListView(
                      key: const ValueKey('step-1'),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        Text(
                          'Pick a Day',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 78,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: 14,
                            separatorBuilder: (c, i) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, i) {
                              final day = DateTime.now().add(Duration(days: i));
                              final sel =
                                  selectedDate != null &&
                                  selectedDate!.year == day.year &&
                                  selectedDate!.month == day.month &&
                                  selectedDate!.day == day.day;
                              return InkWell(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => selectedDate = day);
                                  _loadSlots();
                                },
                                borderRadius: BorderRadius.circular(18),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 62,
                                  decoration: BoxDecoration(
                                    color: sel
                                        ? (isDark
                                              ? AppColors.darkPrimary
                                              : AppColors.navy)
                                        : surface,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: sel ? Colors.transparent : border,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        _weekdays[day.weekday - 1],
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: sel ? Colors.white70 : muted,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '${day.day}',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: sel
                                              ? Colors.white
                                              : (isDark
                                                    ? AppColors.lightText
                                                    : AppColors.darkText),
                                        ),
                                      ),
                                      Text(
                                        _months[day.month - 1],
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: sel ? Colors.white70 : muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Available Times',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _timeSection(isDark, accent, surface, border, muted),
                        const SizedBox(height: 28),
                        AppButton(
                          label: 'Next: Review',
                          onPressed:
                              selectedDate == null || selectedSlot == null
                              ? null
                              : () => setState(() => step = 2),
                        ),
                      ],
                    )
                  : step == 2
                  ? ListView(
                      key: const ValueKey('step-2'),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: border),
                          ),
                          child: Column(
                            children: [
                              _row('Venue', org?.name ?? '', muted),
                              _row(
                                'Service',
                                selectedService?.name ?? '',
                                muted,
                              ),
                              _row(
                                'Specialist',
                                selectedWorker?.name ??
                                    'Any Available Specialist',
                                muted,
                              ),
                              _row(
                                'When',
                                selectedSlot == null
                                    ? ''
                                    : '${_fmtDay(selectedSlot!)} · ${_fmt(selectedSlot!)}',
                                muted,
                              ),
                              if (appliedWorkerFee > 0) ...[
                                _row(
                                  'Service Fee',
                                  selectedService?.priceLabel ?? '',
                                  muted,
                                ),
                                _row(
                                  'Specialist Choice Fee',
                                  _naira(appliedWorkerFee),
                                  muted,
                                ),
                              ],
                              Divider(color: border, height: 24),
                              _row(
                                'Total due at venue',
                                _naira(totalDue),
                                muted,
                                bold: true,
                                valueColor: accent,
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(
                                    LucideIcons.wallet,
                                    size: 14,
                                    color: AppColors.success,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Pay at venue · ₦0 online booking fee',
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _notesCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Notes for specialist (optional)',
                            hintText: 'Any special preferences or requests…',
                          ),
                        ),
                        const SizedBox(height: 28),
                        AppButton(
                          label: 'Confirm Reservation',
                          loading: submitting,
                          onPressed: _confirm,
                        ),
                      ],
                    )
                  : Center(
                      key: const ValueKey('step-3'),
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.8, end: 1.0),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutBack,
                          builder: (context, s, child) =>
                              Transform.scale(scale: s, child: child),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(
                                    alpha: 0.14,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  LucideIcons.checkCircle,
                                  size: 46,
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'Booking Confirmed',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Your slot at ${org?.name ?? 'the venue'} is reserved. Pay upon arrival.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: muted,
                                  fontSize: 14,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 32),
                              AppButton(
                                label: 'View My Bookings',
                                onPressed: () => context.go('/appointments'),
                              ),
                              const SizedBox(height: 12),
                              AppButton(
                                label: 'Back to Home',
                                variant: AppButtonVariant.secondary,
                                onPressed: () => context.go('/home'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    String k,
    String v,
    Color muted, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(color: muted, fontSize: 13.5)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                fontSize: bold ? 16 : 14,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlotOption {
  final DateTime start;
  final List<dynamic> workerIds;
  const _SlotOption({required this.start, this.workerIds = const []});
}
