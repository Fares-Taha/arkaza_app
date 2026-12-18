import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/config/firebase_config.dart';
import '../../models/customer_model.dart';
import '../../providers/customer_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

class AddCustomerScreen extends ConsumerStatefulWidget {
  final String? customerId;

  const AddCustomerScreen({super.key, this.customerId});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();
  String _selectedPropertyId = '';
  String _selectedVisitDate = '';
  String _selectedVisitTime = '';
  String _status = 'New';
  bool _isSubmitting = false;
  List<PropertyOption> _properties = [];
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.customerId != null;
    _loadProperties();
    if (_isEditMode) {
      _loadExistingCustomer();
    }
  }

  Future<void> _loadExistingCustomer() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection(FirebaseConfig.customersCollection)
          .doc(widget.customerId)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _nameController.text = data['name'] ?? '';
          _phoneController.text = data['phone'] ?? '';
          _selectedPropertyId = data['propertyId'] ?? '';
          _selectedVisitDate = data['visitDate'] ?? '';
          _selectedVisitTime = data['visitTime'] ?? '';
          _status = data['status'] ?? 'New';
          _notesController.text = data['notes'] ?? '';
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading customer: $e'.tr),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _loadProperties() async {
    final snapshot = await FirebaseFirestore.instance
        .collection(FirebaseConfig.propertiesCollection)
        .where('status', isEqualTo: 'Available')
        .get();
    setState(() {
      _properties = snapshot.docs
          .map((doc) =>
              PropertyOption(id: doc.id, title: doc.data()['title'] ?? ''))
          .toList();
    });
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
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
      setState(() => _selectedVisitDate =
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
      setState(() {
        final hour = time.hour > 12 ? time.hour - 12 : time.hour;
        final ampm = time.hour >= 12 ? 'PM' : 'AM';
        _selectedVisitTime =
            '${hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')} $ampm';
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(authProvider).user;
      final customer = CustomerModel(
        id: _isEditMode ? widget.customerId! : '',
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        propertyId: _selectedPropertyId,
        salesId: user?.id ?? '',
        salesName: user?.name ?? '',
        visitDate: _selectedVisitDate,
        visitTime: _selectedVisitTime,
        status: _status,
        notes: _notesController.text.trim(),
        createdAt: DateTime.now(),
      );

      if (_isEditMode) {
        // Update existing customer (exclude id and createdAt from update payload)
        final updateData = customer.toJson()
          ..remove('id')
          ..remove('createdAt');
        await FirebaseFirestore.instance
            .collection(FirebaseConfig.customersCollection)
            .doc(widget.customerId)
            .update(updateData);
      } else {
        // Add new customer
        await ref.read(customerProvider.notifier).addCustomer(customer);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode
                ? 'Customer updated successfully'
                : 'Customer added successfully'),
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
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(
          title: Text((_isEditMode ? 'Edit Customer' : 'Add Customer').tr)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppTextField(
                  label: 'Full Name',
                  controller: _nameController,
                  validator: (v) => Validators.name(v)),
              const SizedBox(height: 16),
              AppTextField(
                  label: 'Phone Number',
                  controller: _phoneController,
                  validator: (v) => Validators.phone(v),
                  keyboardType: TextInputType.phone),
              const SizedBox(height: 16),

              // Property Dropdown
              Text('Interested Property'.tr,
                  style: TextStyle(color: AppColors.gray300, fontSize: 14)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.gray800,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPropertyId.isEmpty
                        ? null
                        : _selectedPropertyId,
                    hint: Text('Select Property'.tr,
                        style: TextStyle(color: AppColors.gray400)),
                    isExpanded: true,
                    dropdownColor: AppColors.gray800,
                    style: TextStyle(color: AppColors.white),
                    items: _properties
                        .map((p) =>
                            DropdownMenuItem(value: p.id, child: Text(p.title)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _selectedPropertyId = v ?? ''),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Date & Time
              Row(
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Visit Date',
                      controller:
                          TextEditingController(text: _selectedVisitDate),
                      readOnly: true,
                      onTap: _selectDate,
                      prefixIcon: Icon(Icons.calendar_today,
                          color: AppColors.gray400, size: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppTextField(
                      label: 'Visit Time',
                      controller:
                          TextEditingController(text: _selectedVisitTime),
                      readOnly: true,
                      onTap: _selectTime,
                      prefixIcon: Icon(Icons.access_time,
                          color: AppColors.gray400, size: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Status
              Text('Status'.tr,
                  style: TextStyle(color: AppColors.gray300, fontSize: 14)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  'New',
                  'Interested',
                  'Follow Up',
                  'Not Interested',
                  'Closed'
                ].map((s) {
                  return ChoiceChip(
                    checkmarkColor: AppColors.black,
                    label: Text(s.tr),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                    selectedColor: AppColors.accent,
                    labelStyle: TextStyle(
                        color:
                            _status == s ? AppColors.black : AppColors.white),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              AppTextField(
                  label: 'Notes', controller: _notesController, maxLines: 3),
              const SizedBox(height: 32),

              AppButton(
                  label: 'Add Customer',
                  isLoading: _isSubmitting,
                  onPressed: _submit,
                  icon: Icons.person_add),
            ],
          ),
        ),
      ),
    );
  }
}

class PropertyOption {
  final String id;
  final String title;
  PropertyOption({required this.id, required this.title});
}
