import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../models/leave_model.dart';
import '../../providers/leave_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

class LeaveRequestScreen extends ConsumerStatefulWidget {
  const LeaveRequestScreen({super.key});

  @override
  ConsumerState<LeaveRequestScreen> createState() => _LeaveRequestScreenState();
}

class _LeaveRequestScreenState extends ConsumerState<LeaveRequestScreen> {
  final _reasonController = TextEditingController();
  String _leaveType = AppConstants.leaveCasual;
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isSubmitting = false;

  Future<void> _selectStartDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.accent,
                onPrimary: AppColors.black,
              ),
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _startDate = date);
  }

  Future<void> _selectEndDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate ?? DateTime.now(),
      firstDate: _startDate ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.accent,
                onPrimary: AppColors.black,
              ),
        ),
        child: child!,
      ),
    );
    if (date != null) setState(() => _endDate = date);
  }

  Future<void> _submit() async {
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Please select start and end dates'.tr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating),
      );
      return;
    }
    if (_reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Please enter a reason'.tr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final user = ref.read(authProvider).user;
      if (user == null) return;

      final leave = LeaveModel(
        id: '',
        employeeId: user.id,
        employeeName: user.name,
        type: _leaveType,
        reason: _reasonController.text.trim(),
        status: AppConstants.leavePending,
        startDate: _startDate!,
        endDate: _endDate!,
      );

      await ref.read(leaveProvider.notifier).addLeave(
            leave,
            currentUserRole: user.role,
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Leave request submitted'.tr),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating),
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
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(title: Text('Request Leave'.tr)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Leave Type
            Text('Leave Type'.tr,
                style: TextStyle(color: AppColors.gray300, fontSize: 14)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                AppConstants.leaveSick,
                AppConstants.leaveCasual,
                AppConstants.leaveAnnual,
                AppConstants.leaveEmergency
              ].map((type) {
                return ChoiceChip(
                  checkmarkColor: AppColors.black,
                  label: Text(type.tr),
                  selected: _leaveType == type,
                  onSelected: (_) => setState(() => _leaveType = type),
                  selectedColor: AppColors.accent,
                  labelStyle: TextStyle(
                      color: _leaveType == type
                          ? AppColors.black
                          : AppColors.white),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Date Selection
            AppTextField(
              label: 'Start Date',
              controller: TextEditingController(
                  text: _startDate != null
                      ? '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
                      : ''),
              readOnly: true,
              onTap: _selectStartDate,
              prefixIcon: Icon(Icons.calendar_today,
                  color: AppColors.gray400, size: 18),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'End Date',
              controller: TextEditingController(
                  text: _endDate != null
                      ? '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
                      : ''),
              readOnly: true,
              onTap: _selectEndDate,
              prefixIcon: Icon(Icons.calendar_today,
                  color: AppColors.gray400, size: 18),
            ),
            const SizedBox(height: 16),

            if (_startDate != null && _endDate != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                    'Total Days: ${_endDate!.difference(_startDate!).inDays + 1}'
                        .tr,
                    style: TextStyle(
                        color: AppColors.accent, fontWeight: FontWeight.w600)),
              ),

            AppTextField(
                label: 'Reason',
                controller: _reasonController,
                maxLines: 4,
                validator: (v) =>
                    v?.trim().isEmpty == true ? 'Reason is required' : null),
            const SizedBox(height: 32),

            AppButton(
                label: 'Submit Request',
                isLoading: _isSubmitting,
                onPressed: _submit,
                icon: Icons.send),
          ],
        ),
      ),
    );
  }
}
