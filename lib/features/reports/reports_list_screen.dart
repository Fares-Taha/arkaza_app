import 'package:arkaza_real_estate/core/services/translation_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/report_provider.dart';
import '../../widgets/report_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_view.dart';

class ReportsListContent extends ConsumerStatefulWidget {
  const ReportsListContent({super.key});

  @override
  ConsumerState<ReportsListContent> createState() => _ReportsListContentState();
}

class _ReportsListContentState extends ConsumerState<ReportsListContent> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final user = ref.read(authProvider).user;
      if (user?.isCEO == true) {
        ref.read(reportProvider.notifier).loadAllReports();
      } else {
        ref.read(reportProvider.notifier).loadReportsBySales(user?.id ?? '');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(localeProvider);
    final reportState = ref.watch(reportProvider);
    final authState = ref.watch(authProvider);
    final isCEO = authState.user?.isCEO == true;

    return Scaffold(
      backgroundColor: AppColors.gray900,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: AppColors.gray900,
            surfaceTintColor: Colors.transparent,
            floating: true,
            pinned: true,
            title: Text((isCEO ? 'All Reports' : 'My Reports').tr,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          if (reportState.status == ReportListStatus.loading)
            SliverFillRemaining(
                child: Center(
                    child: CircularProgressIndicator(color: AppColors.accent)))
          else if (reportState.status == ReportListStatus.error)
            SliverFillRemaining(
                child: ErrorView(
                    message: reportState.error ?? 'Error loading reports'))
          else if (reportState.reports.isEmpty)
            const SliverFillRemaining(
              child: EmptyState(
                  icon: Icons.assessment,
                  title: 'No Reports',
                  subtitle: 'Not available yet'),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final report = reportState.reports[index];
                  final canEdit =
                      !isCEO && report.salesId == authState.user?.id;
                  return ReportCard(
                    report: report,
                    onTap: canEdit
                        ? () =>
                            context.push('/daily-report?reportId=${report.id}')
                        : null,
                  );
                },
                childCount: reportState.reports.length,
              ),
            ),
        ],
      ),
      floatingActionButton: isCEO
          ? null
          : FloatingActionButton(
              onPressed: () => context.push('/daily-report'),
              backgroundColor: AppColors.accent,
              child: Icon(Icons.add, color: AppColors.black),
            ),
    );
  }
}
