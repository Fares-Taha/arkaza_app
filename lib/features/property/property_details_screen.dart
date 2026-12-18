import 'dart:convert';
import 'package:arkaza_real_estate/core/services/translation_service.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/theme/app_colors.dart';
import '../../core/config/firebase_config.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/helpers.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/property_provider.dart';
import '../../widgets/app_button.dart';

class PropertyDetailsScreen extends ConsumerStatefulWidget {
  final String propertyId;

  const PropertyDetailsScreen({super.key, required this.propertyId});

  @override
  ConsumerState<PropertyDetailsScreen> createState() =>
      _PropertyDetailsScreenState();
}

class _PropertyDetailsScreenState extends ConsumerState<PropertyDetailsScreen> {
  int _currentPage = 0;
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _deleteProperty(BuildContext context, String propId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceDarkVariant,
        title: Text('Delete Property'.tr,
            style: TextStyle(color: AppColors.white)),
        content: Text(
          'Are you sure you want to delete this property? This action cannot be undone.'
              .tr,
          style: TextStyle(color: AppColors.gray300),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text('Delete'.tr),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        await FirebaseFirestore.instance
            .collection(FirebaseConfig.propertiesCollection)
            .doc(propId)
            .delete();
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Property deleted successfully'.tr),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.pop();
        }
      } catch (e) {
        if (context.mounted) {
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
  }

  Future<void> _openFullscreenGallery(
      int initialIndex, List<String> images) async {
    if (!mounted) return;

    await showDialog(
      context: context,
      barrierColor: Colors.black,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.black,
          insetPadding: EdgeInsets.zero,
          child: Stack(
            children: [
              PageView.builder(
                controller: PageController(initialPage: initialIndex),
                itemCount: images.length,
                itemBuilder: (context, index) {
                  final imageSource = images[index];
                  final imageWidget = imageSource.startsWith('data:image')
                      ? Image.memory(
                          base64Decode(imageSource.split(',').last),
                          fit: BoxFit.contain,
                          width: double.infinity,
                        )
                      : CachedNetworkImage(
                          imageUrl: imageSource,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          placeholder: (_, __) => Center(
                            child: CircularProgressIndicator(
                                color: AppColors.accent),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: AppColors.gray900,
                            child: Icon(Icons.broken_image,
                                color: AppColors.white, size: 48),
                          ),
                        );

                  return GestureDetector(
                    onTap: () => Navigator.of(dialogContext).pop(),
                    child: Container(
                      color: Colors.black,
                      alignment: Alignment.center,
                      child: InteractiveViewer(
                        panEnabled: true,
                        minScale: 1.0,
                        maxScale: 4.0,
                        child: imageWidget,
                      ),
                    ),
                  );
                },
              ),
              Positioned(
                top: 36,
                right: 16,
                child: IconButton(
                  icon: Icon(Icons.close, color: AppColors.white, size: 28),
                  onPressed: () => Navigator.of(dialogContext).pop(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final propertyId = widget.propertyId;

    if (propertyId.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.gray900,
        appBar: AppBar(backgroundColor: AppColors.gray900),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: AppColors.gray400, size: 48),
              SizedBox(height: 12),
              Text(
                'Invalid property selected.'.tr,
                style: TextStyle(color: AppColors.white, fontSize: 18),
              ),
              SizedBox(height: 8),
              Text(
                'Please select a valid property from the list.'.tr,
                style: TextStyle(color: AppColors.gray400),
              ),
            ],
          ),
        ),
      );
    }

    final propertyAsync = ref.watch(propertyDetailProvider(propertyId));

    return propertyAsync.when(
      loading: () => Scaffold(
        backgroundColor: AppColors.gray900,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      ),
      error: (e, _) {
        final errorMessage = e is FirebaseException
            ? e.code == 'permission-denied'
                ? 'You do not have permission to view this property. Please sign in with an authorized account or check your Firestore rules.'
                : e.code == 'not-found'
                    ? 'Property not found.'
                    : 'Unable to load property details.'
            : 'Unable to load property details.';

        return Scaffold(
          backgroundColor: AppColors.gray900,
          appBar: AppBar(backgroundColor: AppColors.gray900),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, color: AppColors.gray400, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    errorMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Please go back to the list and try another property.'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.gray400),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Error: ${e.toString()}'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.gray500, fontSize: 12),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: AppColors.black,
                    ),
                    onPressed: () => context.pop(),
                    child: Text('Back to properties'.tr),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      data: (property) {
        return Scaffold(
          backgroundColor: AppColors.gray900,
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: IconButton(
                icon: Icon(Icons.arrow_back_ios_new,
                    size: 18, color: AppColors.white),
                onPressed: () => context.pop(),
              ),
            ),
            actions: [
              Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  icon: Icon(Icons.edit, color: AppColors.white, size: 20),
                  onPressed: () =>
                      context.push('/add-property?id=${property.id}'),
                ),
              ),
              Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.error, size: 20),
                  onPressed: () => _deleteProperty(context, property.id),
                ),
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image Gallery Stack
                Stack(
                  children: [
                    SizedBox(
                      height: 350,
                      child: PageView.builder(
                        controller: _pageController,
                        onPageChanged: (index) {
                          setState(() {
                            _currentPage = index;
                          });
                        },
                        itemCount: property.images.isEmpty
                            ? 1
                            : property.images.length,
                        itemBuilder: (context, index) {
                          if (property.images.isEmpty) {
                            return Container(
                              color: AppColors.gray700,
                              child: Icon(Icons.apartment,
                                  size: 80, color: AppColors.gray500),
                            );
                          }

                          final imageSource = property.images[index];
                          final child = imageSource.startsWith('data:image')
                              ? () {
                                  try {
                                    final uriParts = imageSource.split(',');
                                    final bytes = base64Decode(uriParts.last);
                                    return Image.memory(bytes,
                                        fit: BoxFit.cover,
                                        width: double.infinity);
                                  } catch (_) {
                                    return Container(
                                      color: AppColors.gray700,
                                      child: Icon(Icons.broken_image,
                                          color: AppColors.gray500, size: 48),
                                    );
                                  }
                                }()
                              : CachedNetworkImage(
                                  imageUrl: imageSource,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  placeholder: (_, __) => Container(
                                    color: AppColors.gray700,
                                    child: Center(
                                      child: CircularProgressIndicator(
                                          color: AppColors.accent),
                                    ),
                                  ),
                                  errorWidget: (_, __, ___) => Container(
                                    color: AppColors.gray700,
                                    child: Icon(Icons.broken_image,
                                        color: AppColors.gray500, size: 48),
                                  ),
                                );

                          return GestureDetector(
                            onTap: () =>
                                _openFullscreenGallery(index, property.images),
                            child: child,
                          );
                        },
                      ),
                    ),
                    // Gradient overlay
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withOpacity(0.6),
                                Colors.transparent,
                                AppColors.gray900.withOpacity(0.95),
                              ],
                              stops: const [0.0, 0.6, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Dots indicator
                    if (property.images.length > 1)
                      Positioned(
                        bottom: 20,
                        left: 0,
                        right: 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children:
                              List.generate(property.images.length, (index) {
                            final isActive = index == _currentPage;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              height: 8,
                              width: isActive ? 24 : 8,
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.white
                                    : AppColors.white.withOpacity(0.4),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            );
                          }),
                        ),
                      ),
                    // Floating Status Chip
                    Positioned(
                      bottom: 20,
                      right: 20,
                      child: _buildStatusChip(property.status),
                    ),
                  ],
                ),

                // Content
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title & Price
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              property.title,
                              style: TextStyle(
                                color: AppColors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            Formatters.formatCurrency(property.price),
                            style: TextStyle(
                              color: AppColors.accent,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on,
                              color: AppColors.gray400, size: 16),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              property.location,
                              style: TextStyle(
                                  color: AppColors.gray400, fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Description
                      Text(
                        'Description'.tr,
                        style: TextStyle(
                            color: AppColors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        property.description.isNotEmpty
                            ? property.description
                            : 'No description available.',
                        style: TextStyle(
                            color: AppColors.gray400,
                            fontSize: 14,
                            height: 1.6),
                      ),
                      const SizedBox(height: 24),

                      // Details Grid
                      Text(
                        'Property Details'.tr,
                        style: TextStyle(
                            color: AppColors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600),
                      ),
                      Chip(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        backgroundColor: AppColors.gray800,
                        label: Text(
                          property.category.tr,
                          style: TextStyle(color: AppColors.white),
                        ),
                      ),
                      const SizedBox(height: 24),
                      GridView.count(
                        padding: EdgeInsets.zero,
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 2.8,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        children: [
                          _buildDetailTile(
                              Icons.bed, 'Bedrooms', '${property.bedrooms}'),
                          _buildDetailTile(Icons.bathtub, 'Bathrooms',
                              '${property.bathrooms}'),
                          _buildDetailTile(Icons.square_foot, 'Area',
                              '${property.area.toInt()} sqft'),
                          _buildDetailTile(
                              Icons.layers, 'Floor', '${property.floor}'),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Map
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Location'.tr,
                            style: TextStyle(
                                color: AppColors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Action Buttons
                      AppButton(
                        label: 'Schedule a Visit',
                        icon: Icons.calendar_today,
                        onPressed: () async {
                          final result = await context.push<bool>(
                            '/schedule-visit?propertyId=${property.id}',
                          );
                          if (result == true && mounted) {
                            ref.read(dashboardProvider.notifier).refresh();
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: 'Open in Google Maps',
                        type: ButtonType.outlined,
                        icon: Icons.map,
                        onPressed: () =>
                            Helpers.openGoogleMaps(property.location),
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
  }

  Widget _buildStatusChip(String status) {
    Color color = status == 'Available'
        ? AppColors.success
        : status == 'Sold'
            ? AppColors.error
            : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.5), width: 1),
      ),
      child: Text(
        status,
        style:
            TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildDetailTile(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.gray800,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gray700, width: 1.0),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: AppColors.accent, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: TextStyle(color: AppColors.gray400, fontSize: 11)),
                Text(value,
                    style: TextStyle(
                        color: AppColors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
