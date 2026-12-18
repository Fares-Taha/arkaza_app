import 'dart:convert';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../core/services/storage_service.dart';
import '../../core/config/firebase_config.dart';
import '../../models/property_model.dart';
import '../../providers/property_provider.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_text_field.dart';
import '../../providers/locale_provider.dart';

class AddPropertyScreen extends ConsumerStatefulWidget {
  final String? propertyId;

  const AddPropertyScreen({super.key, this.propertyId});

  @override
  ConsumerState<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends ConsumerState<AddPropertyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _locationController = TextEditingController();
  final _bedroomsController = TextEditingController();
  final _bathroomsController = TextEditingController();
  final _areaController = TextEditingController();
  final _floorController = TextEditingController();
  String _category = 'Apartment';
  String _status = 'Available';
  List<File> _selectedImages = [];
  List<String> _uploadedUrls = [];
  bool _isUploading = false;

  final _storageService = StorageService();
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.propertyId != null;
    if (_isEditMode) {
      _loadExistingProperty();
    }
  }

  Future<void> _loadExistingProperty() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection(FirebaseConfig.propertiesCollection)
          .doc(widget.propertyId)
          .get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          _titleController.text = data['title'] ?? '';
          _descriptionController.text = data['description'] ?? '';
          _priceController.text = (data['price'] ?? 0).toString();
          _locationController.text = data['location'] ?? '';
          _category = data['category'] ?? 'Apartment';
          _bedroomsController.text = (data['bedrooms'] ?? 0).toString();
          _bathroomsController.text = (data['bathrooms'] ?? 0).toString();
          _areaController.text = (data['area'] ?? 0).toString();
          _floorController.text = (data['floor'] ?? 0).toString();
          _status = data['status'] ?? 'Available';
          _uploadedUrls = List<String>.from(data['images'] ?? []);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading property: $e'.tr),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage(imageQuality: 80);
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images.map((x) => File(x.path)));
      });
    }
  }

  Widget _buildBase64Image(String source) {
    try {
      final uriParts = source.split(',');
      final bytes = base64Decode(uriParts.last);
      return Image.memory(bytes, fit: BoxFit.cover);
    } catch (_) {
      return Container(
        color: AppColors.gray800,
        child: Icon(Icons.broken_image, color: AppColors.gray500),
      );
    }
  }

  Future<void> _useCurrentLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        final newPermission = await Geolocator.requestPermission();
        if (newPermission == LocationPermission.denied) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Location permission denied'.tr),
                backgroundColor: AppColors.warning,
              ),
            );
          }
          return;
        }
      }

      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      final placemarks = await placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );
      final address = placemarks.isNotEmpty
          ? [
              placemarks.first.name,
              placemarks.first.street,
              placemarks.first.locality,
              placemarks.first.subAdministrativeArea,
              placemarks.first.administrativeArea,
              placemarks.first.country,
            ].where((part) => part != null && part.isNotEmpty).join(', ')
          : '';

      setState(() {
        _locationController.text =
            address.isNotEmpty ? address : '${pos.latitude}, ${pos.longitude}';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Location updated'.tr),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error getting location: $e'.tr),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isUploading = true);

    try {
      // Upload new images if any
      if (_selectedImages.isNotEmpty) {
        final newUrls = await _storageService.uploadMultipleImages(
          files: _selectedImages,
          folder: 'properties',
        );
        _uploadedUrls.addAll(newUrls);
      }

      final property = PropertyModel(
        id: _isEditMode ? widget.propertyId! : '',
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        price: double.tryParse(_priceController.text.trim()) ?? 0,
        location: _locationController.text.trim(),
        category: _category,
        images: _uploadedUrls,
        bedrooms: int.tryParse(_bedroomsController.text.trim()) ?? 0,
        bathrooms: int.tryParse(_bathroomsController.text.trim()) ?? 0,
        area: double.tryParse(_areaController.text.trim()) ?? 0,
        floor: int.tryParse(_floorController.text.trim()) ?? 0,
        status: _status,
        createdAt: DateTime.now(),
      );

      if (_isEditMode) {
        // Update existing property (exclude id and createdAt from update payload)
        final updateData = property.toJson()
          ..remove('id')
          ..remove('createdAt');
        await FirebaseFirestore.instance
            .collection(FirebaseConfig.propertiesCollection)
            .doc(widget.propertyId)
            .update(updateData);
      } else {
        // Add new property
        await ref.read(propertyProvider.notifier).addProperty(property);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEditMode
                ? 'Property updated successfully'
                : 'Property added successfully'),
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
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _bedroomsController.dispose();
    _bathroomsController.dispose();
    _areaController.dispose();
    _floorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(
        title: Text((_isEditMode ? 'Edit Property' : 'Add Property').tr),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Photos Section Header
              Row(
                children: [
                  Icon(Icons.photo_library_outlined,
                      color: AppColors.accent, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Property Photos'.tr,
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Scrollable Photos Gallery
              SizedBox(
                height: 120,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    // Add Button Card
                    GestureDetector(
                      onTap: _pickImages,
                      child: Container(
                        width: 120,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          color: AppColors.gray800,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.gray700,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo_outlined,
                                color: AppColors.gray400, size: 28),
                            SizedBox(height: 8),
                            Text(
                              'Add Photo'.tr,
                              style: TextStyle(
                                  color: AppColors.gray400, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Previously uploaded images (_uploadedUrls)
                    ..._uploadedUrls.asMap().entries.map((entry) {
                      final index = entry.key;
                      final url = entry.value;
                      return Container(
                        width: 120,
                        margin: const EdgeInsets.only(right: 12),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: url.startsWith('data:image')
                                    ? _buildBase64Image(url)
                                    : CachedNetworkImage(
                                        imageUrl: url,
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) =>
                                            Container(color: AppColors.gray800),
                                        errorWidget: (_, __, ___) => Container(
                                          color: AppColors.gray800,
                                          child: Icon(Icons.broken_image,
                                              color: AppColors.gray500),
                                        ),
                                      ),
                              ),
                            ),
                            // Delete button
                            Positioned(
                              top: 6,
                              right: 6,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _uploadedUrls.removeAt(index);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.close,
                                      color: AppColors.white, size: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),

                    // Newly selected images (_selectedImages)
                    ..._selectedImages.asMap().entries.map((entry) {
                      final index = entry.key;
                      final file = entry.value;
                      return Container(
                        width: 120,
                        margin: const EdgeInsets.only(right: 12),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  file,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            // Delete button
                            Positioned(
                              top: 6,
                              right: 6,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedImages.removeAt(index);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Colors.black54,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.close,
                                      color: AppColors.white, size: 16),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              AppTextField(
                  label: 'Title',
                  controller: _titleController,
                  validator: (v) => Validators.required(v, 'Title')),
              const SizedBox(height: 16),
              AppTextField(
                  label: 'Description',
                  controller: _descriptionController,
                  maxLines: 3),
              const SizedBox(height: 16),
              AppTextField(
                  label: 'Price (EGP)',
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  validator: (v) => Validators.number(v, 'Price')),
              const SizedBox(height: 16),
              AppTextField(
                  label: 'Location',
                  controller: _locationController,
                  validator: (v) => Validators.required(v, 'Location')),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _useCurrentLocation,
                  icon: Icon(Icons.location_on, size: 18),
                  label: Text('Use Current Location'.tr),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.black,
                    padding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Category'.tr,
                  style: TextStyle(color: AppColors.gray300, fontSize: 14)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children:
                    ['Apartment', 'Villa', 'Office', 'Duplex'].map((category) {
                  final isSelected = _category == category;
                  return ChoiceChip(
                    checkmarkColor: AppColors.black,
                    label: Text(category.tr),
                    selected: isSelected,
                    selectedColor: AppColors.accent,
                    backgroundColor: AppColors.gray800,
                    labelStyle: TextStyle(
                      color: isSelected ? AppColors.black : AppColors.white,
                    ),
                    onSelected: (_) => setState(() => _category = category),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: AppTextField(
                          label: 'Bedrooms',
                          controller: _bedroomsController,
                          keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: AppTextField(
                          label: 'Bathrooms',
                          controller: _bathroomsController,
                          keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                      child: AppTextField(
                          label: 'Area (sqft)',
                          controller: _areaController,
                          keyboardType: TextInputType.number)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: AppTextField(
                          label: 'Floor',
                          controller: _floorController,
                          keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 16),

              // Status
              Text('Status'.tr,
                  style: TextStyle(color: AppColors.gray300, fontSize: 14)),
              const SizedBox(height: 8),
              Row(
                children: ['Available', 'Reserved', 'Sold'].map((s) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      checkmarkColor: AppColors.black,
                      label: Text(s.tr),
                      selected: _status == s,
                      onSelected: (_) => setState(() => _status = s),
                      selectedColor: AppColors.accent,
                      labelStyle: TextStyle(
                          color:
                              _status == s ? AppColors.black : AppColors.white),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),

              AppButton(
                label: 'Add Property',
                isLoading: _isUploading,
                onPressed: _submit,
                icon: Icons.add,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
