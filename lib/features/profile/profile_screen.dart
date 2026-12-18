import 'dart:convert';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/theme_provider.dart';
import '../../providers/locale_provider.dart';
import '../../core/services/translation_service.dart';
import '../../models/user_model.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';

class ProfileContent extends ConsumerStatefulWidget {
  const ProfileContent({Key? key}) : super(key: key);

  @override
  ConsumerState<ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends ConsumerState<ProfileContent> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  bool _isEditing = false;
  bool _isUploading = false;
  File? _selectedImage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setState(() => _selectedImage = File(image.path));
      await _uploadImage();
    }
  }

  Future<void> _uploadImage() async {
    if (_selectedImage == null) return;
    setState(() => _isUploading = true);
    try {
      final user = ref.read(authProvider).user;
      if (user == null) return;

      final storageService = StorageService();
      final url = await storageService.uploadImage(
          file: _selectedImage!, folder: 'profiles');

      final updatedUser = user.copyWith(image: url);
      await ref.read(authProvider.notifier).updateProfile(updatedUser);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Profile image updated'.tr),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating),
        );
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
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _saveProfile() async {
    final user = ref.read(authProvider).user;
    if (user == null) return;

    final updatedUser = user.copyWith(
      name: _nameController.text.trim(),
      phone: _phoneController.text.trim(),
    );

    try {
      await ref.read(authProvider.notifier).updateProfile(updatedUser);

      if (mounted) {
        setState(() => _isEditing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Profile updated'.tr),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating),
        );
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppColors.gray900,
        body: Center(
            child: Text('Not authenticated'.tr,
                style: TextStyle(color: AppColors.gray400))),
      );
    }

    // Only initialize controllers once when editing starts
    if (_isEditing && _nameController.text.isEmpty && user.name.isNotEmpty) {
      _nameController.text = user.name;
      _phoneController.text = user.phone;
    }

    final ImageProvider? profileImageProvider =
        _buildProfileImageProvider(user.image);

    return Scaffold(
      backgroundColor: AppColors.gray900,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 60),

            // Profile Image
            GestureDetector(
              onTap: _pickImage,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: AppColors.accent.withOpacity(0.15),
                    backgroundImage: profileImageProvider,
                    child: user.image.isEmpty
                        ? Text(user.initials,
                            style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 28,
                                fontWeight: FontWeight.w700))
                        : null,
                  ),
                  if (_isUploading)
                    Positioned.fill(
                      child: Container(
                        decoration: const BoxDecoration(
                            color: Colors.black54, shape: BoxShape.circle),
                        child: Center(
                            child: CircularProgressIndicator(
                                color: AppColors.accent, strokeWidth: 2)),
                      ),
                    )
                  else
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: AppColors.accent, shape: BoxShape.circle),
                        child: Icon(Icons.camera_alt,
                            color: AppColors.black, size: 16),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(user.name,
                style: TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6)),
              child: Text(user.role,
                  style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 32),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: AppColors.surfaceDarkVariant,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.gray700, width: 1.0)),
              child: _isEditing
                  ? Column(
                      children: [
                        AppTextField(
                            label: 'Name', controller: _nameController),
                        const SizedBox(height: 16),
                        AppTextField(
                            label: 'Phone',
                            controller: _phoneController,
                            keyboardType: TextInputType.phone),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                                child: AppButton(
                                    label: 'Cancel',
                                    type: ButtonType.outlined,
                                    onPressed: () =>
                                        setState(() => _isEditing = false))),
                            const SizedBox(width: 12),
                            Expanded(
                                child: AppButton(
                                    label: 'Save', onPressed: _saveProfile)),
                          ],
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        _buildInfoRow(Icons.email, 'Email', user.email),
                        Divider(color: AppColors.gray700, height: 24),
                        _buildInfoRow(Icons.phone, 'Phone', user.phone),
                        Divider(color: AppColors.gray700, height: 24),
                        _buildInfoRow(Icons.calendar_today, 'Joined',
                            Formatters.formatDate(user.createdAt)),
                        const SizedBox(height: 16),
                        AppButton(
                            label: 'Edit Profile',
                            type: ButtonType.outlined,
                            onPressed: () => setState(() => _isEditing = true),
                            icon: Icons.edit),
                      ],
                    ),
            ),
            const SizedBox(height: 24),

            // Quick Actions
            _buildActionTile(Icons.notifications, 'Notifications',
                () => context.push('/notifications')),
            _buildActionTile(Icons.event_available, 'Schedules',
                () => context.push('/schedules')),

            if (!user.isCEO) ...[
              _buildActionTile(Icons.fact_check, 'Attendance',
                  () => context.push('/attendance')),
              _buildActionTile(Icons.beach_access, 'Leave Requests',
                  () => context.push('/leave-management')),
            ] else ...[
              _buildActionTile(Icons.people, 'Employee Attendance',
                  () => context.push('/attendance')),
              _buildActionTile(Icons.beach_access, 'Leave Management',
                  () => context.push('/leave-management')),
              _buildActionTile(Icons.analytics, 'Analytics',
                  () => context.push('/analytics')),
            ],

            _buildThemeToggleTile(ref),
            _buildLanguageToggleTile(ref),

            const SizedBox(height: 24),

            // Logout
            AppButton(
              label: 'Sign Out',
              type: ButtonType.danger,
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: AppColors.surfaceDarkVariant,
                    title: Text('Sign Out'.tr,
                        style: TextStyle(color: AppColors.white)),
                    content: Text('Are you sure you want to sign out?'.tr,
                        style: TextStyle(color: AppColors.gray300)),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text('Cancel'.tr)),
                      TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: TextButton.styleFrom(
                              foregroundColor: AppColors.error),
                          child: Text('Sign Out'.tr)),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref.read(authProvider.notifier).logout();
                }
              },
              icon: Icons.logout,
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider? _buildProfileImageProvider(String image) {
    if (image.isEmpty) return null;

    if (image.startsWith('data:image')) {
      final parts = image.split(',');
      if (parts.length != 2) return null;
      try {
        final bytes = base64Decode(parts.last);
        return MemoryImage(bytes);
      } catch (_) {
        return null;
      }
    }

    return CachedNetworkImageProvider(image);
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.accent, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: TextStyle(color: AppColors.gray400, fontSize: 12)),
              Text(value,
                  style: TextStyle(
                      color: AppColors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionTile(IconData icon, String title, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surfaceDarkVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.gray700, width: 1.0),
        ),
        child: ListTile(
          leading: Icon(icon, color: AppColors.accent),
          title: Text(title,
              style: TextStyle(
                  color: AppColors.white, fontWeight: FontWeight.w500)),
          trailing: Icon(Icons.chevron_right, color: AppColors.gray400),
          onTap: onTap,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildThemeToggleTile(WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surfaceDarkVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.gray700, width: 1.0),
        ),
        child: SwitchListTile(
          secondary: Icon(
            isDark ? Icons.dark_mode : Icons.light_mode,
            color: AppColors.accent,
          ),
          title: Text(
            isDark ? 'Dark Mode' : 'Light Mode',
            style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          value: isDark,
          onChanged: (value) {
            ref.read(themeModeProvider.notifier).toggleTheme();
          },
          activeColor: AppColors.accent,
          activeTrackColor: AppColors.gray700,
          inactiveThumbColor: AppColors.gray400,
          inactiveTrackColor: AppColors.gray200,
        ),
      ),
    );
  }

  Widget _buildLanguageToggleTile(WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final isArabic = locale.languageCode == 'ar';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surfaceDarkVariant,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.gray700, width: 1.0),
        ),
        child: SwitchListTile(
          secondary: Icon(
            Icons.language,
            color: AppColors.accent,
          ),
          title: Text(
            'Language'.tr,
            style: TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: Text(
            isArabic ? 'العربية' : 'English',
            style: TextStyle(
              color: AppColors.gray400,
              fontSize: 12,
            ),
          ),
          value: isArabic,
          onChanged: (value) {
            ref.read(localeProvider.notifier).toggleLocale();
          },
          activeColor: AppColors.accent,
          activeTrackColor: AppColors.gray700,
          inactiveThumbColor: AppColors.gray400,
          inactiveTrackColor: AppColors.gray200,
        ),
      ),
    );
  }
}
