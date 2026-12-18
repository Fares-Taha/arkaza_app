import 'package:flutter/material.dart';
import 'package:arkaza_real_estate/core/services/translation_service.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/daily_report_model.dart';

class ReportCard extends StatelessWidget {
  final DailyReportModel report;
  final VoidCallback? onTap;

  const ReportCard({super.key, required this.report, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surfaceDarkVariant,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.gray700, width: 1.0),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.date,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (report.salesName.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.white.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.white.withOpacity(0.08),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.person_outline,
                                size: 12,
                                color: AppColors.gray300,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                report.salesName,
                                style: TextStyle(
                                  color: AppColors.gray300,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    Formatters.relativeTime(report.createdAt),
                    style: TextStyle(color: AppColors.gray400, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildBadge('Calls', report.calls, Icons.phone),
                  _buildBadge(
                      'Active', report.activeCalls, Icons.phone_in_talk),
                  _buildBadge('Requests', report.requests, Icons.request_page),
                  _buildBadge('Meetings', report.meetings, Icons.people),
                  _buildBadge('Visits', report.visits, Icons.visibility),
                  _buildBadge('Ads', report.ads, Icons.campaign),
                ],
              ),
              if (report.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  report.notes,
                  style: TextStyle(color: AppColors.gray400, fontSize: 13),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBadge(String label, int value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.gray800,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.accent, size: 14),
          const SizedBox(width: 4),
          Text('$value'.tr,
            style: TextStyle(
                color: AppColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(width: 2),
          Text(
            label,
            style: TextStyle(color: AppColors.gray400, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
