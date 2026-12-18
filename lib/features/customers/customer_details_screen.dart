import 'package:arkaza_real_estate/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/helpers.dart';
import '../../core/utils/formatters.dart';
import '../../core/config/firebase_config.dart';
import '../../core/services/notification_service.dart';
import '../../models/customer_model.dart';
import '../../providers/customer_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/app_button.dart';

class CustomerDetailsScreen extends ConsumerStatefulWidget {
  final String customerId;

  const CustomerDetailsScreen({super.key, required this.customerId});

  @override
  ConsumerState<CustomerDetailsScreen> createState() =>
      _CustomerDetailsScreenState();
}

class _CustomerDetailsScreenState extends ConsumerState<CustomerDetailsScreen> {
  List<Map<String, dynamic>> _meetings = [];

  @override
  void initState() {
    super.initState();
    _loadMeetings();
  }

  Future<void> _loadMeetings() async {
    final snapshot = await FirebaseFirestore.instance
        .collection(FirebaseConfig.meetingsCollection)
        .where('customerId', isEqualTo: widget.customerId)
        .orderBy('createdAt', descending: true)
        .get();

    _meetings = snapshot.docs.map((doc) => doc.data()).toList();
  }

  Future<void> _updateStatus(String newStatus) async {
    try {
      await FirebaseFirestore.instance
          .collection(FirebaseConfig.customersCollection)
          .doc(widget.customerId)
          .update({'status': newStatus});

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Status updated to $newStatus'.tr),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'.tr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _deleteCustomer() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceDarkVariant,
        title: Text('Delete Customer'.tr,
            style: TextStyle(color: AppColors.white)),
        content: Text(
          'Are you sure you want to delete this customer? This action cannot be undone.'
              .tr,
          style: TextStyle(color: AppColors.gray300),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text('Delete'.tr),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseConfig.customersCollection)
            .doc(widget.customerId)
            .delete();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Customer deleted successfully'.tr),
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
              content: Text('Error deleting customer: $e'.tr),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    if (widget.customerId.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.gray900,
        appBar: AppBar(title: Text('Customer Details'.tr)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: AppColors.gray400, size: 48),
              SizedBox(height: 12),
              Text(
                'Invalid customer selected.'.tr,
                style: TextStyle(color: AppColors.white, fontSize: 18),
              ),
              SizedBox(height: 8),
              Text(
                'Please select a valid customer from the list.'.tr,
                style: TextStyle(color: AppColors.gray400),
              ),
            ],
          ),
        ),
      );
    }

    final customerAsync = ref.watch(customerDetailProvider(widget.customerId));

    return customerAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.gray900,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppColors.gray900,
        appBar: AppBar(title: Text('Customer Details'.tr)),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.info_outline, color: AppColors.gray400, size: 48),
              const SizedBox(height: 12),
              Text(
                'This customer was removed.'.tr,
                style: TextStyle(color: AppColors.white, fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                'You can go back to the list.'.tr,
                style: TextStyle(color: AppColors.gray400),
              ),
              const SizedBox(height: 12),
              Text(
                'Error: ${e.toString()}'.tr,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.gray500, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
      data: (c) {
        return Scaffold(
          backgroundColor: AppColors.gray900,
          appBar: AppBar(
            title: Text('Customer Details'.tr),
            actions: [
              IconButton(
                icon: const Icon(Icons.edit),
                onPressed: () =>
                    context.push('/add-customer?id=${widget.customerId}'),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: _deleteCustomer,
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: AppColors.accent.withOpacity(0.15),
                        child: Text(
                          c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        c.name,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        c.phone,
                        style: TextStyle(
                          color: AppColors.gray400,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Helpers.makePhoneCall(c.phone),
                        icon: const Icon(Icons.phone, size: 18),
                        label: Text('Call'.tr),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.success,
                          side: const BorderSide(color: AppColors.success),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Helpers.openWhatsApp(c.phone),
                        icon: const Icon(Icons.chat, size: 18),
                        label: Text('WhatsApp'.tr),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.success,
                          side: const BorderSide(color: AppColors.success),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'Status'.tr,
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    'New',
                    'Interested',
                    'Not Interested',
                    'Follow Up',
                    'Closed'
                  ].map((status) {
                    final isSelected = c.status == status;
                    return ChoiceChip(
                      checkmarkColor: Colors.black,
                      label: Text(status.tr),
                      selected: isSelected,
                      onSelected: (_) => _updateStatus(status),
                      selectedColor: AppColors.accent,
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.black : AppColors.white,
                        fontSize: 12,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),
                _buildInfoRow(
                    'Visit Date'.tr, c.visitDate.isEmpty ? '—' : c.visitDate),
                _buildInfoRow(
                    'Visit Time'.tr, c.visitTime.isEmpty ? '—' : c.visitTime),
                _buildInfoRow('Created'.tr, Formatters.formatDate(c.createdAt)),
                const SizedBox(height: 16),
                if (c.notes.isNotEmpty) ...[
                  Text(
                    'Notes'.tr,
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.gray800,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      c.notes,
                      style: TextStyle(
                        color: AppColors.gray300,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                Text(
                  'Meeting History'.tr,
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                if (_meetings.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No meetings scheduled'.tr,
                      style: TextStyle(color: AppColors.gray400),
                    ),
                  )
                else
                  ..._meetings.map((m) => _buildMeetingTile(m)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: AppColors.gray400, fontSize: 14)),
          Text(value,
              style: TextStyle(
                  color: AppColors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildMeetingTile(Map<String, dynamic> meeting) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray800,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${meeting['.trdate'] ?? ''} at ${meeting['time'] ?? ''}',
                  style: TextStyle(
                      color: AppColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
                Text(
                  meeting['notes'] ?? 'No notes'.tr,
                  style: TextStyle(color: AppColors.gray400, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
