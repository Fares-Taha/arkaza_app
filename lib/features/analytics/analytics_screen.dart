import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/app_card.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  int _selectedTabIndex = 0;
  int? _expandedAgentIndex;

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

    if (dashState.isLoading) {
      return Scaffold(
        backgroundColor: AppColors.gray900,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    final stats = dashState.stats;
    final salesPerf = dashState.salesPerformance;
    final propStats = dashState.propertyStats;

    // Overview statistics calculations
    final propertiesCount = stats['properties'] ?? 0;
    final customersCount = stats['customers'] ?? 0;
    final attendanceToday = stats['attendanceToday'] ?? 0;
    final completedMeetingsToday = stats['meetingsToday'] ?? 0;
    final reportsToday = stats['reportsToday'] ?? 0;
    final visitsToday = stats['visitsToday'] ?? 0;
    final leaveRequestsToday = stats['leaveRequestsToday'] ?? 0;

    // Property segment calculations
    final available = (propStats['available'] as int?) ?? 0;
    final sold = (propStats['sold'] as int?) ?? 0;
    final reserved = (propStats['reserved'] as int?) ?? 0;
    final totalProperties = available + sold + reserved;
    final safeTotalProperties = totalProperties > 0 ? totalProperties : 1;

    final availablePct = (available / safeTotalProperties * 100);
    final soldPct = (sold / safeTotalProperties * 100);
    final reservedPct = (reserved / safeTotalProperties * 100);

    return Scaffold(
      backgroundColor: AppColors.gray900,
      appBar: AppBar(
        backgroundColor: AppColors.gray900,
        elevation: 0,
        title: Text(
          'Analytics'.tr,
          style: TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh_rounded, color: AppColors.white),
            onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Premium sliding tab selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: _buildTabSelector(),
          ),

          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _buildSelectedTabContent(
                  propertiesCount: propertiesCount,
                  customersCount: customersCount,
                  attendanceToday: attendanceToday,
                  completedMeetingsToday: completedMeetingsToday,
                  reportsToday: reportsToday,
                  visitsToday: visitsToday,
                  leaveRequestsToday: leaveRequestsToday,
                  salesPerf: salesPerf,
                  available: available,
                  sold: sold,
                  reserved: reserved,
                  totalProperties: totalProperties,
                  availablePct: availablePct,
                  soldPct: soldPct,
                  reservedPct: reservedPct,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Segment Tab Bar Builder
  Widget _buildTabSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.gray800,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gray700),
      ),
      child: Row(
        children: [
          _buildTabItem(0, 'Overview', Icons.analytics_outlined),
          _buildTabItem(1, 'Inventory', Icons.apartment_outlined),
          _buildTabItem(2, 'Leaderboard', Icons.emoji_events_outlined),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, String label, IconData icon) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? AppColors.black : AppColors.gray400,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? AppColors.black : AppColors.gray300,
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Returns content depending on selected tab index
  Widget _buildSelectedTabContent({
    required int propertiesCount,
    required int customersCount,
    required int attendanceToday,
    required int completedMeetingsToday,
    required int reportsToday,
    required int visitsToday,
    required int leaveRequestsToday,
    required List<Map<String, dynamic>> salesPerf,
    required int available,
    required int sold,
    required int reserved,
    required int totalProperties,
    required double availablePct,
    required double soldPct,
    required double reservedPct,
  }) {
    switch (_selectedTabIndex) {
      case 0:
        return _buildOverviewTab(
          propertiesCount: propertiesCount,
          customersCount: customersCount,
          attendanceToday: attendanceToday,
          completedMeetingsToday: completedMeetingsToday,
          reportsToday: reportsToday,
          visitsToday: visitsToday,
          leaveRequestsToday: leaveRequestsToday,
          salesPerfCount: salesPerf.length,
        );
      case 1:
        return _buildInventoryTab(
          available: available,
          sold: sold,
          reserved: reserved,
          totalProperties: totalProperties,
          availablePct: availablePct,
          soldPct: soldPct,
          reservedPct: reservedPct,
        );
      case 2:
        return _buildLeaderboardTab(salesPerf: salesPerf);
      default:
        return const SizedBox.shrink();
    }
  }

  // --- OVERVIEW TAB ---
  Widget _buildOverviewTab({
    required int propertiesCount,
    required int customersCount,
    required int attendanceToday,
    required int completedMeetingsToday,
    required int reportsToday,
    required int visitsToday,
    required int leaveRequestsToday,
    required int salesPerfCount,
  }) {
    final totalSales = salesPerfCount > 0 ? salesPerfCount : 0;
    final attendanceProgress =
        totalSales > 0 ? (attendanceToday / totalSales).clamp(0.0, 1.0) : 0.0;
    final reportsProgress =
        totalSales > 0 ? (reportsToday / totalSales).clamp(0.0, 1.0) : 0.0;
    final visitsProgress = completedMeetingsToday > 0
        ? (visitsToday / completedMeetingsToday).clamp(0.0, 1.0)
        : 0.0;

    return Column(
      key: const ValueKey('overview_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Today's Pulse".tr,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        // Pulse Card with responsive wrapping gauges
        AppCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Center(
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              runAlignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: 110,
                  child: RadialPulseIndicator(
                    title: 'Attendance',
                    value: '$attendanceToday/$totalSales',
                    progress: attendanceProgress,
                    color: const Color(0xFF9C27B0), // Purple
                    icon: Icons.how_to_reg_rounded,
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: RadialPulseIndicator(
                    title: 'Reports',
                    value: '$reportsToday/$totalSales',
                    progress: reportsProgress,
                    color: AppColors.success,
                    icon: Icons.assignment_turned_in_rounded,
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: RadialPulseIndicator(
                    title: 'Completed Meetings',
                    value: '$completedMeetingsToday',
                    progress: totalSales > 0
                        ? (completedMeetingsToday / totalSales).clamp(0.0, 1.0)
                        : 0.0,
                    color: AppColors.info,
                    icon: Icons.people_alt_rounded,
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: RadialPulseIndicator(
                    title: 'Leave Requests',
                    value: '$leaveRequestsToday',
                    progress: totalSales > 0
                        ? (leaveRequestsToday / totalSales).clamp(0.0, 1.0)
                        : 0.0,
                    color: AppColors.warning,
                    icon: Icons.beach_access_rounded,
                  ),
                ),
                SizedBox(
                  width: 110,
                  child: RadialPulseIndicator(
                    title: 'Completed Visits',
                    value: '$visitsToday',
                    progress: visitsProgress,
                    color: AppColors.orange,
                    icon: Icons.handshake_rounded,
                  ),
                ),
              ],
            ),
          ),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),

        const SizedBox(height: 24),
        Text(
          "Key Metrics".tr,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),

        // 2x2 Grid of Sparkline KPI cards
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: [
            KPIOverviewCard(
              title: 'Total Properties',
              value: '$propertiesCount',
              icon: Icons.apartment_rounded,
              iconColor: AppColors.info,
              sparklineData: [
                4.0,
                5.0,
                5.0,
                6.0,
                6.0,
                8.0,
                propertiesCount.toDouble()
              ],
            )
                .animate()
                .fadeIn(duration: 400.ms, delay: 100.ms)
                .slideY(begin: 0.05, end: 0),
            KPIOverviewCard(
              title: 'Customers',
              value: '$customersCount',
              icon: Icons.people_alt_rounded,
              iconColor: AppColors.success,
              sparklineData: [
                15.0,
                18.0,
                24.0,
                22.0,
                30.0,
                35.0,
                customersCount.toDouble()
              ],
            )
                .animate()
                .fadeIn(duration: 400.ms, delay: 150.ms)
                .slideY(begin: 0.05, end: 0),
            KPIOverviewCard(
              title: 'Completed Meetings',
              value: '$completedMeetingsToday',
              icon: Icons.calendar_month_rounded,
              iconColor: AppColors.warning,
              sparklineData: [
                1.0,
                4.0,
                2.0,
                3.0,
                5.0,
                2.0,
                completedMeetingsToday.toDouble()
              ],
            )
                .animate()
                .fadeIn(duration: 400.ms, delay: 200.ms)
                .slideY(begin: 0.05, end: 0),
            KPIOverviewCard(
              title: 'Visits Today',
              value: '$visitsToday',
              icon: Icons.directions_walk_rounded,
              iconColor: const Color(0xFFE91E63), // Pink
              sparklineData: [
                0.0,
                2.0,
                1.0,
                3.0,
                2.0,
                4.0,
                visitsToday.toDouble()
              ],
            )
                .animate()
                .fadeIn(duration: 400.ms, delay: 250.ms)
                .slideY(begin: 0.05, end: 0),
          ],
        ),
      ],
    );
  }

  // --- INVENTORY TAB ---
  Widget _buildInventoryTab({
    required int available,
    required int sold,
    required int reserved,
    required int totalProperties,
    required double availablePct,
    required double soldPct,
    required double reservedPct,
  }) {
    return Column(
      key: const ValueKey('inventory_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Distribution".tr,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            children: [
              // Premium Donut Chart with Center Stats
              SizedBox(
                height: 180,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 5,
                        centerSpaceRadius: 60,
                        centerSpaceColor: Colors.transparent,
                        sections: [
                          PieChartSectionData(
                            value: available > 0 ? available.toDouble() : 0.1,
                            color: AppColors.success,
                            title: '',
                            radius: 18,
                          ),
                          PieChartSectionData(
                            value: sold > 0 ? sold.toDouble() : 0.1,
                            color: AppColors.error,
                            title: '',
                            radius: 18,
                          ),
                          PieChartSectionData(
                            value: reserved > 0 ? reserved.toDouble() : 0.1,
                            color: AppColors.warning,
                            title: '',
                            radius: 18,
                          ),
                        ],
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$totalProperties'.tr,
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Properties'.tr,
                          style: TextStyle(
                            color: AppColors.gray400,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Custom detailed progress indicators
              _buildPropertyProgressBar(
                  'Available', available, availablePct, AppColors.success),
              const SizedBox(height: 16),
              _buildPropertyProgressBar('Sold', sold, soldPct, AppColors.error),
              const SizedBox(height: 16),
              _buildPropertyProgressBar(
                  'Reserved', reserved, reservedPct, AppColors.warning),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.05, end: 0),
      ],
    );
  }

  Widget _buildPropertyProgressBar(
      String label, int value, double percentage, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.4),
                        blurRadius: 4,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            Text(
              '$value (${percentage.toStringAsFixed(0)}%)'.tr,
              style: TextStyle(
                color: AppColors.gray400,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage / 100,
            backgroundColor: AppColors.gray800,
            color: color,
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  // --- LEADERBOARD TAB ---
  Widget _buildLeaderboardTab({required List<Map<String, dynamic>> salesPerf}) {
    if (salesPerf.isEmpty) {
      return AppCard(
        margin: EdgeInsets.zero,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No sales data available'.tr,
              style: TextStyle(color: AppColors.gray400),
            ),
          ),
        ),
      );
    }

    final topThree = salesPerf.take(3).toList();
    final restOfAgents = salesPerf.skip(3).toList();

    return Column(
      key: const ValueKey('leaderboard_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Top Performers".tr,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 12),
        // Beautiful 3D Podium stand
        LeaderboardPodium(topThree: topThree)
            .animate()
            .fadeIn(duration: 400.ms)
            .slideY(begin: 0.05, end: 0),

        const SizedBox(height: 24),

        if (restOfAgents.isNotEmpty) ...[
          Text(
            "Ranking Details".tr,
            style: TextStyle(
              color: AppColors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: restOfAgents.length,
              itemBuilder: (context, index) {
                return _buildAgentRow(index, restOfAgents[index])
                    .animate()
                    .fadeIn(duration: 350.ms, delay: (index * 50).ms)
                    .slideX(begin: 0.03, end: 0);
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAgentRow(int index, Map<String, dynamic> agent) {
    final rank = index + 4;
    final name = agent['name'] as String? ?? 'Agent';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final conversionRate =
        double.tryParse(agent['conversionRate']?.toString() ?? '0') ?? 0.0;
    final totalCustomers = agent['totalCustomers'] ?? 0;
    final closedDeals = agent['closedDeals'] ?? 0;
    final activePipeline = totalCustomers - closedDeals;
    final isExpanded = _expandedAgentIndex == index;

    Color progressColor;
    String ratingText;
    IconData ratingIcon;
    if (conversionRate >= 50.0) {
      progressColor = AppColors.success;
      ratingText = "Elite Agent";
      ratingIcon = Icons.military_tech_rounded;
    } else if (conversionRate >= 20.0) {
      progressColor = AppColors.warning;
      ratingText = "Pro Performer";
      ratingIcon = Icons.workspace_premium_rounded;
    } else {
      progressColor = AppColors.info;
      ratingText = "Active Builder";
      ratingIcon = Icons.bolt_rounded;
    }

    return Column(
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _expandedAgentIndex = isExpanded ? null : index;
            });
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Rank circle
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.gray800,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$rank'.tr,
                    style: TextStyle(
                      color: AppColors.gray400,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Avatar
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.accent.withOpacity(0.12),
                  child: Text(
                    initials,
                    style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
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
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            '$totalCustomers customers'.tr,
                            style: TextStyle(
                              color: AppColors.gray400,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '•',
                            style: TextStyle(
                                color: AppColors.gray600, fontSize: 10),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$closedDeals closed'.tr,
                            style: TextStyle(
                              color: AppColors.gray400,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      // Small progress bar indicator
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: conversionRate / 100,
                          backgroundColor: AppColors.gray800,
                          color: progressColor,
                          minHeight: 3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),

                // Rate badge with expansion indicator arrow
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: progressColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                        color: progressColor.withOpacity(0.2), width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${conversionRate.toStringAsFixed(1)}%'.tr,
                        style: TextStyle(
                          color: progressColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: progressColor,
                        size: 14,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Expandable Detail View
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          child: isExpanded
              ? Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  margin:
                      const EdgeInsets.only(left: 52, right: 16, bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.gray900.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gray800, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(ratingIcon, color: progressColor, size: 16),
                              const SizedBox(width: 6),
                              Text(
                                ratingText,
                                style: TextStyle(
                                  color: progressColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            "Rank #$rank".tr,
                            style: TextStyle(
                              color: AppColors.gray500,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(color: AppColors.gray800, height: 1),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildExpandedDetailItem("Total Pipeline",
                              "$totalCustomers", Icons.group_outlined),
                          _buildExpandedDetailItem(
                              "Closed Deals",
                              "$closedDeals",
                              Icons.assignment_turned_in_outlined),
                          _buildExpandedDetailItem(
                              "In Progress",
                              "$activePipeline",
                              Icons.pending_actions_outlined),
                        ],
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
        if (index < index + 1) // Draw line separator between rows
          Divider(color: AppColors.gray800, height: 1, indent: 52),
      ],
    );
  }

  Widget _buildExpandedDetailItem(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.gray400, size: 16),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(
            color: AppColors.gray500,
            fontSize: 9,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ==========================================
// CUSTOM HELPER WIDGETS
// ==========================================

// --- Sparkline Custom Painter ---
class SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;

  SparklinePainter({required this.data, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final stepX = size.width / (data.length - 1);

    double minVal = data.first;
    double maxVal = data.first;
    for (var val in data) {
      if (val < minVal) minVal = val;
      if (val > maxVal) maxVal = val;
    }

    final range = maxVal - minVal == 0 ? 1.0 : maxVal - minVal;

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height -
          ((data[i] - minVal) / range * size.height * 0.7 + size.height * 0.15);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withOpacity(0.15),
          color.withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SparklinePainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.color != color;
}

// --- Radial Progress Circle for Overview Segment ---
class RadialPulseIndicator extends StatelessWidget {
  final String title;
  final String value;
  final double progress;
  final Color color;
  final IconData icon;

  const RadialPulseIndicator({
    super.key,
    required this.title,
    required this.value,
    required this.progress,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 98,
              height: 98,
              child: CircularProgressIndicator(
                value: progress,
                strokeWidth: 9.5,
                backgroundColor: color.withOpacity(0.08),
                color: color,
                strokeCap: StrokeCap.round,
              ),
            ),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withOpacity(0.06),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: TextStyle(
            color: AppColors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          title,
          style: TextStyle(
            color: AppColors.gray400,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// --- KPI Card with Mini Sparkline ---
class KPIOverviewCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final List<double> sparklineData;

  const KPIOverviewCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.sparklineData,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceDarkVariant,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.gray700, width: 1.0),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: iconColor, size: 18),
                ),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.gray400,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                color: AppColors.white,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 24,
              width: double.infinity,
              child: CustomPaint(
                painter: SparklinePainter(
                  data: sparklineData,
                  color: iconColor.withOpacity(0.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- 3D-like Podium Widget ---
class LeaderboardPodium extends StatelessWidget {
  final List<Map<String, dynamic>> topThree;

  const LeaderboardPodium({super.key, required this.topThree});

  @override
  Widget build(BuildContext context) {
    if (topThree.isEmpty) return const SizedBox.shrink();

    final first = topThree.isNotEmpty ? topThree[0] : null;
    final second = topThree.length > 1 ? topThree[1] : null;
    final third = topThree.length > 2 ? topThree[2] : null;

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // 2nd Place
          if (second != null)
            Expanded(
              child: _buildPodiumColumn(
                context: context,
                agent: second,
                rank: 2,
                height: 85,
                color: const Color(0xFFC0C0C0), // Silver
                badgeIcon: Icons.emoji_events,
              ),
            )
          else
            const Expanded(child: SizedBox.shrink()),

          // 1st Place (Middle, tallest)
          if (first != null)
            Expanded(
              child: _buildPodiumColumn(
                context: context,
                agent: first,
                rank: 1,
                height: 115,
                color: const Color(0xFFFFD700), // Gold
                badgeIcon: Icons.workspace_premium_rounded,
              ),
            )
          else
            const Expanded(child: SizedBox.shrink()),

          // 3rd Place
          if (third != null)
            Expanded(
              child: _buildPodiumColumn(
                context: context,
                agent: third,
                rank: 3,
                height: 70,
                color: const Color(0xFFCD7F32), // Bronze
                badgeIcon: Icons.stars,
              ),
            )
          else
            const Expanded(child: SizedBox.shrink()),
        ],
      ),
    );
  }

  Widget _buildPodiumColumn({
    required BuildContext context,
    required Map<String, dynamic> agent,
    required int rank,
    required double height,
    required Color color,
    required IconData badgeIcon,
  }) {
    final rateStr = agent['conversionRate']?.toString() ?? '0.0';
    final name = agent['name'] as String? ?? 'Agent';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        // Upward glowing spotlight beam behind column & avatar
        Positioned(
          bottom: 0,
          left: 10,
          right: 10,
          top: 15,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withOpacity(0.08),
                  Colors.transparent,
                ],
              ),
              borderRadius: BorderRadius.circular(80),
            ),
          ),
        ),

        // Podium Column Content
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: color.withOpacity(0.8),
                          width: rank == 1 ? 2.5 : 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: color.withOpacity(0.12),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: rank == 1 ? 28 : 23,
                      backgroundColor: const Color(0xFF141414),
                      child: Text(
                        initials,
                        style: TextStyle(
                          color: color,
                          fontSize: rank == 1 ? 20 : 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      badgeIcon,
                      size: rank == 1 ? 12 : 10,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            if (rank == 1) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.local_fire_department_rounded,
                      color: Color(0xFFFF9800), size: 13),
                  const SizedBox(width: 2),
                  Text(
                    'ON FIRE'.tr,
                    style: TextStyle(
                      color: Colors.orange,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '$rateStr%'.tr,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Podium block base
            Container(
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.gray800,
                    AppColors.gray900.withOpacity(0.6),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
                border: Border(
                  top: BorderSide(
                      color: color.withOpacity(0.4),
                      width: rank == 1 ? 2.0 : 1.0),
                  left: BorderSide(color: AppColors.gray700, width: 1),
                  right: BorderSide(color: AppColors.gray700, width: 1),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  '#$rank'.tr,
                  style: TextStyle(
                    color: color.withOpacity(0.6),
                    fontSize: rank == 1 ? 26 : 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
