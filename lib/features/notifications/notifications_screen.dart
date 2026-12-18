import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/config/firebase_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/translation_service.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  Stream<List<NotificationModel>> _notificationsStream(String receiverId) {
    return FirebaseFirestore.instance
        .collection(FirebaseConfig.notificationsCollection)
        .where('receiverId', isEqualTo: receiverId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromJson({
                  ...doc.data(),
                  'id': doc.id,
                }))
            .toList());
  }

  Future<void> _markAsRead(NotificationModel notification) async {
    if (notification.isRead) return;

    await FirebaseFirestore.instance
        .collection(FirebaseConfig.notificationsCollection)
        .doc(notification.id)
        .update({'isRead': true});
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.gray900,
        appBar: AppBar(title: Text('Notifications'.tr)),
        body: Center(
          child: Text('Please sign in to view notifications'.tr,
              style: TextStyle(color: AppColors.gray400)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(
        title: Text('Notifications'.tr),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<List<NotificationModel>>(
        stream: _notificationsStream(user.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Unable to load notifications'.tr,
                  style: TextStyle(color: AppColors.error)),
            );
          }

          final notifications = snapshot.data ?? [];

          if (notifications.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_none,
                        size: 48, color: AppColors.gray500),
                    const SizedBox(height: 12),
                    Text('No notifications yet'.tr,
                        style: TextStyle(color: AppColors.white, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text('Your activity updates will appear here'.tr,
                        style: TextStyle(color: AppColors.gray400)),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifications.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = notifications[index];
              return InkWell(
                onTap: () async {
                  await _markAsRead(item);
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: item.isRead
                        ? AppColors.surfaceDarkVariant
                        : AppColors.gray800,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: item.isRead
                          ? AppColors.gray700
                          : AppColors.accent.withOpacity(0.35),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: AppColors.accent.withOpacity(0.16),
                        child: Icon(
                          item.isRead
                              ? Icons.notifications_outlined
                              : Icons.notifications_active,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title.tr,
                              style: TextStyle(
                                color: AppColors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              item.body.tr,
                              style: TextStyle(color: AppColors.gray300),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _formatDate(item.createdAt),
                              style: TextStyle(
                                  color: AppColors.gray500, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime value) {
    return '${value.day}/${value.month}/${value.year} ${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }
}
