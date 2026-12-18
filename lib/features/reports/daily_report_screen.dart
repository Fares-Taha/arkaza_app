import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/validators.dart';
import '../../models/daily_report_model.dart';
import '../../providers/report_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

class DailyReportScreen extends ConsumerStatefulWidget {
  final String? reportId;

  const DailyReportScreen({super.key, this.reportId});

  @override
  ConsumerState<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends ConsumerState<DailyReportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _callsController = TextEditingController();
  final _activeCallsController = TextEditingController();
  final _requestsController = TextEditingController();
  final _meetingsController = TextEditingController();
  final _visitsController = TextEditingController();
  final _adsController = TextEditingController();
  final _notesController = TextEditingController();
  DailyReportModel? _existingReport;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.reportId != null && widget.reportId!.isNotEmpty) {
      _loadExistingReport();
    }
  }

  Future<void> _loadExistingReport() async {
    try {
      final report = await ref
          .read(reportProvider.notifier)
          .getReportById(widget.reportId!);
      if (report == null) return;
      setState(() {
        _existingReport = report;
        _callsController.text = report.calls.toString();
        _activeCallsController.text = report.activeCalls.toString();
        _requestsController.text = report.requests.toString();
        _meetingsController.text = report.meetings.toString();
        _visitsController.text = report.visits.toString();
        _adsController.text = report.ads.toString();
        _notesController.text = report.notes;
      });
    } catch (_) {
      // ignore load errors here; user can still submit a new report
    }
  }

  @override
  void dispose() {
    _callsController.dispose();
    _activeCallsController.dispose();
    _requestsController.dispose();
    _meetingsController.dispose();
    _visitsController.dispose();
    _adsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(authProvider).user;
      if (user == null) throw Exception('Not authenticated');
      if (user.isCEO || user.isSales != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Only sales users can submit daily reports'.tr),
              backgroundColor: AppColors.warning,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final now = DateTime.now();
      final today = Formatters.reportDate(now);

      if (_existingReport != null) {
        final updatedReport = _existingReport!.copyWith(
          calls: int.tryParse(_callsController.text) ?? 0,
          activeCalls: int.tryParse(_activeCallsController.text) ?? 0,
          requests: int.tryParse(_requestsController.text) ?? 0,
          meetings: int.tryParse(_meetingsController.text) ?? 0,
          visits: int.tryParse(_visitsController.text) ?? 0,
          ads: int.tryParse(_adsController.text) ?? 0,
          notes: _notesController.text.trim(),
        );
        await ref.read(reportProvider.notifier).updateReport(updatedReport);
      } else {
        final exists = await ref
            .read(reportProvider.notifier)
            .hasReportForDate(user.id, today);
        if (exists) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content:
                    Text('You have already submitted a report for today'.tr),
                backgroundColor: AppColors.warning,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          return;
        }

        final report = DailyReportModel(
          id: '',
          salesId: user.id,
          salesName: user.name,
          date: today,
          calls: int.tryParse(_callsController.text) ?? 0,
          activeCalls: int.tryParse(_activeCallsController.text) ?? 0,
          requests: int.tryParse(_requestsController.text) ?? 0,
          meetings: int.tryParse(_meetingsController.text) ?? 0,
          visits: int.tryParse(_visitsController.text) ?? 0,
          leaveRequests: 0,
          ads: int.tryParse(_adsController.text) ?? 0,
          notes: _notesController.text.trim(),
          createdAt: now,
        );

        await ref.read(reportProvider.notifier).addReport(report);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_existingReport != null
                ? 'Daily report updated successfully'
                : 'Daily report submitted successfully'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'.tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(
        title: Text(
            (_existingReport != null ? 'Edit Daily Report' : 'Daily Report')
                .tr),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Report for ${Formatters.formatDate(DateTime.now())}'.tr,
                style: TextStyle(color: AppColors.gray300, fontSize: 14),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                      child: AppTextField(
                          label: 'Calls',
                          controller: _callsController,
                          keyboardType: TextInputType.number,
                          validator: (v) => Validators.required(v, 'Calls'))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: AppTextField(
                          label: 'Active Calls',
                          controller: _activeCallsController,
                          keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: AppTextField(
                          label: 'Requests',
                          controller: _requestsController,
                          keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: AppTextField(
                          label: 'Meetings',
                          controller: _meetingsController,
                          keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: AppTextField(
                          label: 'Visits',
                          controller: _visitsController,
                          keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: AppTextField(
                          label: 'Ads',
                          controller: _adsController,
                          keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                  label: 'Notes', controller: _notesController, maxLines: 4),
              const SizedBox(height: 32),
              AppButton(
                  label: 'Submit Report',
                  isLoading: _isSubmitting,
                  onPressed: _submit,
                  icon: Icons.send),
            ],
          ),
        ),
      ),
    );
  }
}
