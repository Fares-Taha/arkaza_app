import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/app_card.dart';
import '../../widgets/error_view.dart';

class CeoDashboardContent extends ConsumerStatefulWidget {
  const CeoDashboardContent({super.key});

  @override
  ConsumerState<CeoDashboardContent> createState() =>
      _CeoDashboardContentState();
}

class _CeoDashboardContentState extends ConsumerState<CeoDashboardContent> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(dashboardProvider.notifier).loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final dashState = ref.watch(dashboardProvider);
    final authState = ref.watch(authProvider);
    final user = authState.user;

    return Scaffold(
      backgroundColor: AppColors.gray900,
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.gray800,
        onRefresh: () => ref.read(dashboardProvider.notifier).refresh(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Custom Premium App Bar
            SliverAppBar(
              backgroundColor: AppColors.gray900,
              surfaceTintColor: Colors.transparent,
              floating: true,
              pinned: true,
              elevation: 0,
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.dashboard_outlined,
                      color: AppColors.accent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Dashboard'.tr,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.notifications_outlined,
                      color: AppColors.gray300),
                  onPressed: () {},
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () => context.push('/profile'),
                  child: Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.accent.withOpacity(0.2),
                      child: Text(
                        user?.initials ?? '?',
                        style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            if (dashState.isLoading && dashState.stats.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
              )
            else if (dashState.error != null && dashState.stats.isEmpty)
              SliverFillRemaining(
                child: ErrorView(
                  message: dashState.error!,
                  onRetry: () => ref.read(dashboardProvider.notifier).refresh(),
                ),
              )
            else ...[
              // Greeting Banner
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.gray800,
                        AppColors.gray900,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.gray700,
                      width: 1.0,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good ${_getTimeGreeting()},'.tr,
                        style: TextStyle(
                          color: AppColors.gray400,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.name ?? 'CEO Overview',
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Real-time Business Status Overview'.tr,
                            style: TextStyle(
                              color: AppColors.accentLight.withOpacity(0.9),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),
              ),

              // Stats Grid
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1.15,
                    children: [
                      _buildStatCard(
                        context,
                        title: 'Present Today',
                        value: '${dashState.stats['attendanceToday'] ?? 0}',
                        icon: Icons.how_to_reg,
                        iconColor: AppColors.success,
                        onTap: () => context.push('/attendance'),
                        index: 0,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Meetings Today',
                        value: '${dashState.stats['meetingsToday'] ?? 0}',
                        icon: Icons.handshake,
                        iconColor: AppColors.info,
                        onTap: null,
                        index: 1,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Visits Today',
                        value: '${dashState.stats['visitsToday'] ?? 0}',
                        icon: Icons.visibility,
                        iconColor: AppColors.warning,
                        onTap: null,
                        index: 2,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Reports Today',
                        value: '${dashState.stats['reportsToday'] ?? 0}',
                        icon: Icons.assessment,
                        iconColor: AppColors.accent,
                        onTap: () => context.push('/reports'),
                        index: 3,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Properties',
                        value: '${dashState.stats['properties'] ?? 0}',
                        icon: Icons.apartment,
                        iconColor: AppColors.accent,
                        onTap: () => context.go('/home'),
                        index: 4,
                      ),
                      _buildStatCard(
                        context,
                        title: 'Customers',
                        value: '${dashState.stats['customers'] ?? 0}',
                        icon: Icons.people,
                        iconColor: AppColors.success,
                        onTap: () => context.go('/customers'),
                        index: 5,
                      ),
                    ],
                  ),
                ),
              ),

              // Property Inventory (Segmented Bar & Legend)
              SliverToBoxAdapter(
                child: _buildPropertyInventoryCard(dashState.propertyStats)
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 150.ms)
                    .slideY(begin: 0.1, end: 0),
              ),

              // Quick Actions
              SliverToBoxAdapter(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Quick Actions'.tr,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildQuickAction(
                              Icons.analytics,
                              'Analytics',
                              () => context.push('/analytics'),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildQuickAction(
                              Icons.beach_access,
                              'Leaves',
                              () => context.push('/leave-management'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _buildQuickAction(
                              Icons.add_business,
                              'Add Property',
                              () => context.push('/add-property'),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: _buildQuickAction(
                              Icons.person_add,
                              'Add Customer',
                              () => context.push('/add-customer'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ).animate().fadeIn(duration: 450.ms, delay: 200.ms),
              ),

              // Sales Performance Section
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Top Sales Performance'.tr,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (dashState.salesPerformance.isEmpty)
                        AppCard(
                          margin: EdgeInsets.zero,
                          child: Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'No sales data yet'.tr,
                                style: TextStyle(color: AppColors.gray400),
                              ),
                            ),
                          ),
                        )
                      else
                        ...dashState.salesPerformance
                            .take(5)
                            .toList()
                            .asMap()
                            .entries
                            .map((entry) {
                          final index = entry.key;
                          final s = entry.value;
                          return _buildSalesLeaderboardItem(index, s)
                              .animate()
                              .fadeIn(
                                  duration: 350.ms,
                                  delay: (250 + (index * 50)).ms)
                              .slideY(begin: 0.08, end: 0);
                        }),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getTimeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Morning';
    if (hour < 17) return 'Afternoon';
    return 'Evening';
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required VoidCallback? onTap,
    required int index,
  }) {
    final card = Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDarkVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.gray700,
          width: 1.0,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: iconColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: iconColor, size: 20),
                    ),
                    if (onTap != null)
                      Icon(
                        Icons.arrow_forward_ios,
                        color: AppColors.gray500,
                        size: 11,
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        color: AppColors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.gray400,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return card
        .animate()
        .fadeIn(duration: 350.ms, delay: (80 * index).ms)
        .slideY(begin: 0.1, end: 0);
  }

  Widget _buildPropertyInventoryCard(Map<String, dynamic> propStats) {
    final total = propStats['total'] as int? ?? 0;
    final available = propStats['available'] as int? ?? 0;
    final sold = propStats['sold'] as int? ?? 0;
    final reserved = propStats['reserved'] as int? ?? 0;

    final double availablePercent = total > 0 ? (available / total) : 0.0;
    final double soldPercent = total > 0 ? (sold / total) : 0.0;
    final double reservedPercent = total > 0 ? (reserved / total) : 0.0;

    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Property Inventory'.tr,
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Total: $total'.tr,
                  style: TextStyle(
                    color: AppColors.accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Segmented Bar
          if (total > 0)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: [
                    if (available > 0)
                      Expanded(
                        flex: available,
                        child: Container(color: AppColors.success),
                      ),
                    if (reserved > 0)
                      Expanded(
                        flex: reserved,
                        child: Container(color: AppColors.warning),
                      ),
                    if (sold > 0)
                      Expanded(
                        flex: sold,
                        child: Container(color: AppColors.error),
                      ),
                  ],
                ),
              ),
            )
          else
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.gray800,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          const SizedBox(height: 16),
          // Legends
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInventoryLegendItem(
                'Available',
                available,
                (availablePercent * 100).toStringAsFixed(0),
                AppColors.success,
              ),
              _buildInventoryLegendItem(
                'Reserved',
                reserved,
                (reservedPercent * 100).toStringAsFixed(0),
                AppColors.warning,
              ),
              _buildInventoryLegendItem(
                'Sold',
                sold,
                (soldPercent * 100).toStringAsFixed(0),
                AppColors.error,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInventoryLegendItem(
    String label,
    int value,
    String percentage,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: AppColors.gray400,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '$value ($percentage%)'.tr,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAction(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceDarkVariant,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.gray700,
            width: 1.0,
          ),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.accent.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.accent, size: 24),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSalesLeaderboardItem(int index, Map<String, dynamic> s) {
    final name = s['name'] ?? '';
    final closedDeals = s['closedDeals'] ?? 0;
    final totalCustomers = s['totalCustomers'] ?? 0;

    double conversionPercent = 0.0;
    try {
      conversionPercent = double.tryParse('${s['conversionRate']}') ?? 0.0;
    } catch (_) {}

    Color rankBgColor;
    Color rankTextColor = AppColors.white;
    Widget? rankBadge;

    if (index == 0) {
      rankBgColor = AppColors.white; // 1st Place - White
      rankTextColor = AppColors.black;
      rankBadge =
          Icon(Icons.workspace_premium, color: AppColors.white, size: 16);
    } else if (index == 1) {
      rankBgColor = AppColors.gray300; // 2nd Place - Silver Gray
      rankTextColor = AppColors.black;
      rankBadge =
          Icon(Icons.workspace_premium, color: AppColors.gray300, size: 16);
    } else if (index == 2) {
      rankBgColor = AppColors.gray500; // 3rd Place - Medium Gray
      rankTextColor = AppColors.white;
      rankBadge =
          Icon(Icons.workspace_premium, color: AppColors.gray500, size: 16);
    } else {
      rankBgColor = AppColors.gray700;
    }

    String initials = '?';
    if (name.isNotEmpty) {
      final parts = name.trim().split(' ');
      if (parts.length >= 2) {
        initials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      } else {
        initials = name[0].toUpperCase();
      }
    }

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              // Rank
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: rankBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}'.tr,
                        style: TextStyle(
                          color: rankTextColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  if (rankBadge != null)
                    Positioned(
                      top: -8,
                      right: -6,
                      child: rankBadge,
                    ),
                ],
              ),
              const SizedBox(width: 12),
              // Avatar
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.accent.withOpacity(0.12),
                child: Text(
                  initials,
                  style: TextStyle(
                    color: AppColors.accent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$closedDeals closed / $totalCustomers total'.tr,
                      style: TextStyle(
                        color: AppColors.gray400,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              // Rate
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${conversionPercent.toStringAsFixed(1)}%'.tr,
                    style: TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    'conv. rate'.tr,
                    style: TextStyle(
                      color: AppColors.gray500,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: conversionPercent / 100,
              backgroundColor: AppColors.gray800,
              valueColor: AlwaysStoppedAnimation<Color>(
                index == 0
                    ? AppColors.accent
                    : AppColors.accent.withOpacity(0.7),
              ),
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }
}
