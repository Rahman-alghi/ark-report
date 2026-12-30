import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/enums.dart';
import '../core/theme.dart';
import '../core/utils/formatters.dart';
import '../models/report_model.dart';
import 'status_chip.dart';

IconData reportCategoryIcon(ReportCategory category) => switch (category) {
      ReportCategory.listrik => Icons.bolt_rounded,
      ReportCategory.furniture => Icons.chair_alt_rounded,
      ReportCategory.ac => Icons.ac_unit_rounded,
      ReportCategory.kebersihan => Icons.cleaning_services_rounded,
      ReportCategory.it => Icons.wifi_rounded,
      ReportCategory.lainnya => Icons.build_circle_outlined,
    };

class ReportCard extends StatelessWidget {
  const ReportCard({
    super.key,
    required this.report,
    required this.onTap,
    this.showReporter = false,
  });

  final ReportModel report;
  final VoidCallback onTap;
  final bool showReporter;

  String get _title {
    final description = report.description.trim();
    if (description.isNotEmpty) {
      final firstLine = description.split(RegExp(r'\r?\n')).first;
      return firstLine.length > 46
          ? '${firstLine.substring(0, 46).trimRight()}…'
          : firstLine;
    }
    return report.buildingName.isEmpty
        ? report.category.label
        : report.buildingName;
  }

  String get _location {
    final parts = <String>[
      if (report.buildingName.isNotEmpty) report.buildingName,
      if (report.roomLocation.isNotEmpty) report.roomLocation,
    ];
    if (parts.isEmpty) return report.campusName.isEmpty ? '-' : report.campusName;
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Material(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpace.radiusLg),
        elevation: 0,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpace.radiusLg),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpace.radiusMd),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: report.photoUrl.isEmpty
                        ? Container(
                            color: AppColors.surfaceContainer,
                            child: Icon(
                              reportCategoryIcon(report.category),
                              size: 28,
                              color: AppColors.primary,
                            ),
                          )
                        : CachedNetworkImage(
                            imageUrl: report.photoUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: AppColors.surfaceContainer,
                              child: const Center(
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: AppColors.surfaceContainer,
                              child: Icon(
                                reportCategoryIcon(report.category),
                                size: 28,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              _title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpace.xs),
                          StatusChip(status: report.status, compact: true),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Expanded(
                            child: Text(
                              _location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_outlined,
                            size: 14,
                            color: AppColors.outline,
                          ),
                          const SizedBox(width: AppSpace.xs),
                          Text(
                            Formatters.relative(report.createdAt),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.outline,
                            ),
                          ),
                          if (showReporter && report.reporterName.isNotEmpty) ...[
                            const SizedBox(width: AppSpace.sm),
                            Expanded(
                              child: Text(
                                report.reporterName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.outline,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
