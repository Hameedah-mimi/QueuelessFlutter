import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/services/api_client.dart';
import '../../core/services/data_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/status_badge.dart';

class AppointmentDetailScreen extends StatefulWidget {
  final String id;
  const AppointmentDetailScreen({super.key, required this.id});

  @override
  State<AppointmentDetailScreen> createState() => _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  Map<String, dynamic>? data;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await context.read<ApiClient>().dio.get('/appointments/${widget.id}/');
      if (!mounted) return;
      setState(() {
        data = Map<String, dynamic>.from(res.data as Map);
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

  Future<void> _cancel() async {
    try {
      await DataService(context.read<ApiClient>()).cancelAppointment(widget.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment cancelled')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiClient.extractError(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Appointment details')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(child: Text(error!))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _row('Service', '${data?['service_name'] ?? data?['service']?['name'] ?? ''}'),
                          _row('Organization',
                              '${data?['organization_name'] ?? data?['organization']?['name'] ?? ''}'),
                          _row('When', '${data?['scheduled_at'] ?? ''}'),
                          _row('Price', '₦${data?['price'] ?? ''}'),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Status',
                                    style: TextStyle(color: AppColors.mutedText)),
                                StatusBadge.fromStatus('${data?['status'] ?? ''}'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSurface : AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.border),
                      ),
                      child: Column(
                        children: [
                          const Text('Digital check-in pass',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 16),
                          QrImageView(
                            data: 'queueless://appointment/${widget.id}',
                            size: 160,
                            backgroundColor: Colors.white,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if ((data?['status'] ?? '') != 'cancelled' &&
                        (data?['status'] ?? '') != 'completed')
                      AppButton(
                        label: 'Cancel appointment',
                        variant: AppButtonVariant.danger,
                        onPressed: _cancel,
                      ),
                  ],
                ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: AppColors.mutedText)),
          Flexible(
            child: Text(v,
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
