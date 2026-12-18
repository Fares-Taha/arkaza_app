import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/helpers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/customer_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';

class CustomersListContent extends ConsumerStatefulWidget {
  const CustomersListContent({super.key});

  @override
  ConsumerState<CustomersListContent> createState() =>
      _CustomersListContentState();
}

class _CustomersListContentState extends ConsumerState<CustomersListContent> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    // Delay the provider modification to after widget tree building
    Future.microtask(() {
      if (!mounted) return;
      final user = ref.read(authProvider).user;
      if (user?.isCEO == true) {
        ref.read(customerProvider.notifier).loadAllCustomers();
      } else {
        ref
            .read(customerProvider.notifier)
            .loadCustomersBySales(user?.id ?? '');
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final customerState = ref.watch(customerProvider);
    final authState = ref.watch(authProvider);
    final isCEO = authState.user?.isCEO == true;

    var filtered =
        customerState.customers.where((c) => c.id.isNotEmpty).toList();
    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((c) =>
              c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              c.phone.contains(_searchQuery))
          .toList();
    }

    return Scaffold(
      backgroundColor: AppColors.gray900,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: AppColors.gray900,
            surfaceTintColor: Colors.transparent,
            floating: true,
            pinned: true,
            title: Text('Customers'.tr,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            actions: [
              IconButton(
                  icon: const Icon(Icons.search), onPressed: _showSearchDialog),
              IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => context.push('/add-customer')),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: TextStyle(color: AppColors.white),
                  decoration: InputDecoration(
                    hintText: 'Search customers...',
                    hintStyle: TextStyle(color: AppColors.gray400),
                    prefixIcon: Icon(Icons.search, color: AppColors.gray400),
                    filled: true,
                    fillColor: AppColors.gray800,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
          ),
          if (customerState.status == CustomerListStatus.loading)
            SliverFillRemaining(
              child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent)),
            )
          else if (customerState.status == CustomerListStatus.error)
            SliverFillRemaining(
              child: ErrorView(
                message: customerState.error ?? 'Failed to load customers',
                onRetry: () {
                  final user = ref.read(authProvider).user;
                  if (user?.isCEO == true) {
                    ref.read(customerProvider.notifier).loadAllCustomers();
                  } else {
                    ref
                        .read(customerProvider.notifier)
                        .loadCustomersBySales(user?.id ?? '');
                  }
                },
              ),
            )
          else if (filtered.isEmpty)
            const SliverFillRemaining(
              child: EmptyState(
                icon: Icons.people_outline,
                title: 'No Customers Yet',
                subtitle: 'Add your first customer to get started',
                actionLabel: 'Add Customer',
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final customer = filtered[index];
                  return CustomerCard(
                    customer: customer,
                    onTap: () => context.push('/customer/${customer.id}'),
                    onCall: () => Helpers.makePhoneCall(customer.phone),
                    onWhatsApp: () => Helpers.openWhatsApp(customer.phone),
                  );
                },
                childCount: filtered.length,
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add-customer'),
        backgroundColor: AppColors.accent,
        child: Icon(Icons.person_add, color: AppColors.black),
      ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceDarkVariant,
        title: Text('Search Customers'.tr,
            style: TextStyle(color: AppColors.white)),
        content: TextField(
          autofocus: true,
          style: TextStyle(color: AppColors.white),
          decoration: InputDecoration(
            hintText: 'Name or phone number',
            hintStyle: TextStyle(color: AppColors.gray400),
          ),
          onSubmitted: (v) {
            setState(() => _searchQuery = v);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}
