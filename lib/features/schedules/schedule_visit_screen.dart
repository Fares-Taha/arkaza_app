import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../core/config/firebase_config.dart';
import '../../models/meeting_model.dart';
import '../../providers/meeting_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

class ScheduleVisitScreen extends ConsumerStatefulWidget {
  final String? propertyId;

  const ScheduleVisitScreen({super.key, this.propertyId});

  @override
  ConsumerState<ScheduleVisitScreen> createState() =>
      _ScheduleVisitScreenState();
}

class _ScheduleVisitScreenState extends ConsumerState<ScheduleVisitScreen> {
  final _notesController = TextEditingController();
  String _selectedPropertyId = '';
  String _selectedCustomerId = '';
  String _selectedCustomerSalesId = '';
  String _selectedDate = '';
  String _selectedTime = '';
  String _selectedStatus = 'Scheduled';
  bool _isSubmitting = false;
  List<Map<String, dynamic>> _properties = [];
  List<Map<String, dynamic>> _customers = [];

  @override
  void initState() {
    super.initState();
    if (widget.propertyId != null && widget.propertyId!.isNotEmpty) {
      _selectedPropertyId = widget.propertyId!;
    }
    _loadData();
  }

  Future<void> _loadData() async {
    final propsSnapshot = await FirebaseFirestore.instance
        .collection(FirebaseConfig.propertiesCollection)
        .where('status', isEqualTo: 'Available')
        .get();

    final user = ref.read(authProvider).user;
    Query<Map<String, dynamic>> custQuery = FirebaseFirestore.instance
        .collection(FirebaseConfig.customersCollection);
    if (user?.isSales == true) {
      custQuery = custQuery.where('salesId', isEqualTo: user!.id);
    }
    final custSnapshot = await custQuery.get();

    setState(() {
      _properties = propsSnapshot.docs
          .map((doc) => {'id': doc.id, 'name': doc.data()['title'] ?? ''})
          .toList();
      _customers = custSnapshot.docs
          .map((doc) => {
                'id': doc.id,
                'name': doc.data()['name'] ?? '',
                'salesId': doc.data()['salesId'] ?? '',
              })
          .toList();

      if (widget.propertyId != null &&
          widget.propertyId!.isNotEmpty &&
          _properties.any((p) => (p['id'] as String?) == widget.propertyId)) {
        _selectedPropertyId = widget.propertyId!;
      }
    });
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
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
    if (date != null) {
      setState(() => _selectedDate =
          '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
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
    if (time != null) {
      final hour = time.hour > 12
          ? time.hour - 12
          : time.hour == 0
              ? 12
              : time.hour;
      final ampm = time.hour >= 12 ? 'PM' : 'AM';
      setState(() => _selectedTime =
          '${hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} $ampm');
    }
  }

  String _resolveSalesName() {
    final selection = _customers.firstWhere(
      (customer) => customer['id'] == _selectedCustomerId,
      orElse: () => {},
    );
    return (selection['salesName'] as String?)?.trim().isNotEmpty == true
        ? selection['salesName'] as String
        : ref.read(authProvider).user?.name ?? '';
  }

  Future<void> _submit() async {
    if (_selectedPropertyId.isEmpty ||
        _selectedCustomerId.isEmpty ||
        _selectedDate.isEmpty ||
        _selectedTime.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Please fill all required fields'.tr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final user = ref.read(authProvider).user;
      if (user == null) {
        throw Exception('Not authenticated');
      }
      if (user.isCEO || user.isSales != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Only sales users can schedule visits'.tr),
              backgroundColor: AppColors.warning,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final meetingSalesId = resolveMeetingSalesId(
        currentUserId: user.id,
        currentUserRole: user.role,
        customerSalesId: _selectedCustomerSalesId,
      );

      final meeting = MeetingModel(
        id: '',
        propertyId: _selectedPropertyId,
        customerId: _selectedCustomerId,
        salesId: meetingSalesId,
        salesName: _resolveSalesName(),
        date: _selectedDate,
        time: _selectedTime,
        notes: _notesController.text.trim(),
        status: _selectedStatus,
        scheduleType: 'visit',
        createdAt: DateTime.now(),
      );

      await ref.read(meetingProvider.notifier).addMeeting(
            meeting,
            currentUserRole: user.role,
          );
      await ref.read(dashboardProvider.notifier).refresh();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Visit scheduled successfully'.tr),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating),
        );
        context.pop(true);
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
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(title: Text('Schedule Visit'.tr)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Property
            Text('Property'.tr,
                style: TextStyle(color: AppColors.gray300, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                  color: AppColors.gray800,
                  borderRadius: BorderRadius.circular(12)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value:
                      _selectedPropertyId.isEmpty ? null : _selectedPropertyId,
                  hint: Text('Select Property'.tr,
                      style: TextStyle(color: AppColors.gray400)),
                  isExpanded: true,
                  dropdownColor: AppColors.gray800,
                  style: TextStyle(color: AppColors.white),
                  items: _properties
                      .map((p) => DropdownMenuItem<String>(
                          value: (p['id'] as String?) ?? '',
                          child: Text((p['name'] as String?) ?? '')))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _selectedPropertyId = v ?? ''),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Customer
            Text('Customer'.tr,
                style: TextStyle(color: AppColors.gray300, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                  color: AppColors.gray800,
                  borderRadius: BorderRadius.circular(12)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value:
                      _selectedCustomerId.isEmpty ? null : _selectedCustomerId,
                  hint: Text('Select Customer'.tr,
                      style: TextStyle(color: AppColors.gray400)),
                  isExpanded: true,
                  dropdownColor: AppColors.gray800,
                  style: TextStyle(color: AppColors.white),
                  items: _customers
                      .map((c) => DropdownMenuItem<String>(
                          value: (c['id'] as String?) ?? '',
                          child: Text((c['name'] as String?) ?? '')))
                      .toList(),
                  onChanged: (v) {
                    final selectedCustomer = _customers.firstWhere(
                      (c) => (c['id'] as String?) == (v ?? ''),
                      orElse: () => <String, dynamic>{},
                    );
                    setState(() {
                      _selectedCustomerId = v ?? '';
                      _selectedCustomerSalesId =
                          (selectedCustomer['salesId'] as String?) ?? '';
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Date & Time
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Date',
                    controller: TextEditingController(text: _selectedDate),
                    readOnly: true,
                    onTap: _selectDate,
                    prefixIcon: Icon(Icons.calendar_today,
                        color: AppColors.gray400, size: 18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AppTextField(
                    label: 'Time',
                    controller: TextEditingController(text: _selectedTime),
                    readOnly: true,
                    onTap: _selectTime,
                    prefixIcon: Icon(Icons.access_time,
                        color: AppColors.gray400, size: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            Text('Status'.tr,
                style: TextStyle(color: AppColors.gray300, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                  color: AppColors.gray800,
                  borderRadius: BorderRadius.circular(12)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedStatus,
                  isExpanded: true,
                  dropdownColor: AppColors.gray800,
                  style: TextStyle(color: AppColors.white),
                  items: ['Scheduled', 'Completed', 'Cancelled']
                      .map((status) => DropdownMenuItem<String>(
                            value: status,
                            child: Text(status),
                          ))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedStatus = value);
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            AppTextField(
                label: 'Notes', controller: _notesController, maxLines: 3),
            const SizedBox(height: 32),

            AppButton(
                label: 'Schedule Visit',
                isLoading: _isSubmitting,
                onPressed: _submit,
                icon: Icons.event),
          ],
        ),
      ),
    );
  }
}
