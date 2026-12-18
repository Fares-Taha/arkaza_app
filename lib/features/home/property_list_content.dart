import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../models/property_model.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/property_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/property_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';
import '../../widgets/stat_card.dart';

class PropertyListContent extends ConsumerStatefulWidget {
  const PropertyListContent({super.key});

  @override
  ConsumerState<PropertyListContent> createState() =>
      _PropertyListContentState();
}

class _PropertyListContentState extends ConsumerState<PropertyListContent> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _categoryFilter = 'All';
  String _statusFilter = 'All';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(propertyProvider.notifier).loadProperties();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PropertyModel> _applyFilters(List<PropertyModel> properties) {
    var filtered = properties;
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((p) =>
              p.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              p.location.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }
    if (_categoryFilter != 'All') {
      filtered = filtered.where((p) => p.category == _categoryFilter).toList();
    }
    if (_statusFilter != 'All') {
      filtered = filtered.where((p) => p.status == _statusFilter).toList();
    }
    return filtered;
  }

  String _getGreetingName(UserModel? user) {
    if (user == null) return 'Agent';
    final trimmedName = user.name.trim();
    if (trimmedName.isEmpty) return 'Agent';
    return trimmedName.split(' ').first;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final propertyState = ref.watch(propertyProvider);
    final authState = ref.watch(authProvider);
    final filtered = propertyState.status == PropertyListStatus.loaded
        ? _applyFilters(
            propertyState.properties.where((p) => p.id.isNotEmpty).toList())
        : <PropertyModel>[];

    return Scaffold(
      backgroundColor: AppColors.gray900,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: AppColors.gray900,
            surfaceTintColor: Colors.transparent,
            floating: true,
            pinned: true,
            expandedHeight: 170,
            automaticallyImplyLeading: false,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              title: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, ${_getGreetingName(authState.user)} 👋'.tr,
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Find your next property with ease'.tr,
                    style: TextStyle(
                      color: AppColors.gray400,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.gray900, AppColors.gray800],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () => context.push('/notifications')),
              IconButton(
                icon: const Icon(Icons.filter_alt_outlined),
                onPressed: _showFilterBottomSheet,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.gray800,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => setState(() => _searchQuery = v),
                      style: TextStyle(color: AppColors.white),
                      decoration: InputDecoration(
                        hintText: 'Search properties...',
                        hintStyle: TextStyle(color: AppColors.gray400),
                        prefixIcon:
                            Icon(Icons.search, color: AppColors.gray400),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      children: [
                        'All',
                        'Apartment',
                        'Villa',
                        'Office',
                        'Duplex'
                      ].map((category) {
                        final isSelected = _categoryFilter == category ||
                            (_categoryFilter == 'All' && category == 'All');
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            checkmarkColor: AppColors.black,
                            label: Text(category.tr),
                            selected: isSelected,
                            selectedColor: AppColors.accent,
                            backgroundColor: AppColors.gray800,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.black
                                  : AppColors.white,
                            ),
                            onSelected: (_) {
                              setState(() => _categoryFilter = category);
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Stats cards
          if (propertyState.status == PropertyListStatus.loaded) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSummaryCard(
                      label: 'Total',
                      value: '${propertyState.properties.length}',
                      icon: Icons.apartment,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 10),
                    _buildSummaryCard(
                      label: 'Available',
                      value:
                          '${propertyState.properties.where((p) => p.isAvailable).length}',
                      icon: Icons.check_circle,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 10),
                    _buildSummaryCard(
                      label: 'Sold',
                      value:
                          '${propertyState.properties.where((p) => p.isSold).length}',
                      icon: Icons.sell,
                      color: AppColors.error,
                    ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
          ],

          // Properties List
          if (propertyState.status == PropertyListStatus.loading)
            SliverFillRemaining(
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent)),
            )
          else if (propertyState.status == PropertyListStatus.error)
            SliverFillRemaining(
              child: ErrorView(
                message: propertyState.error ?? 'Failed to load properties',
                onRetry: () =>
                    ref.read(propertyProvider.notifier).loadProperties(),
              ),
            )
          else if (filtered.isEmpty)
            const SliverFillRemaining(
              child: EmptyState(
                icon: Icons.apartment,
                title: 'No Properties Found',
                subtitle: 'Add your first property to get started',
                actionLabel: 'Add Property',
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final property = filtered[index];
                  return PropertyCard(
                    property: property,
                    onTap: () => context.push('/property/${property.id}'),
                  );
                },
                childCount: filtered.length,
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add-property'),
        backgroundColor: AppColors.accent,
        child: Icon(Icons.add, color: AppColors.black),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceDarkVariant,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.gray600),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 18),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.gray400,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: TextStyle(
                color: AppColors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceDarkVariant,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Filter Properties'.tr,
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Status'.tr,
                    style: TextStyle(color: AppColors.gray300, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children:
                        ['All', 'Available', 'Reserved', 'Sold'].map((status) {
                      final isSelected = _statusFilter == status;
                      return ChoiceChip(
                        checkmarkColor: AppColors.black,
                        label: Text(status.tr),
                        selected: isSelected,
                        onSelected: (selected) {
                          setModalState(() => _statusFilter = status);
                          setState(() => _statusFilter = status);
                        },
                        selectedColor: AppColors.accent,
                        labelStyle: TextStyle(
                          color: isSelected ? AppColors.black : AppColors.white,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
