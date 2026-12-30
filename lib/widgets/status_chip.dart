import 'package:flutter/material.dart';

import '../core/enums.dart';
import '../core/theme.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.compact = false});

  final ReportStatus status;
  final bool compact;

  Color get _background => switch (status) {
        ReportStatus.baru => AppColors.errorContainer,
        ReportStatus.diproses => AppColors.secondaryFixed,
        ReportStatus.selesai => AppColors.primaryFixed,
        ReportStatus.ditolak => AppColors.errorContainer,
      };

  Color get _foreground => switch (status) {
        ReportStatus.baru => AppColors.onErrorContainer,
        ReportStatus.diproses => AppColors.onSecondaryFixedVariant,
        ReportStatus.selesai => AppColors.onPrimaryFixedVariant,
        ReportStatus.ditolak => AppColors.onErrorContainer,
      };

  String get _label =>
      status == ReportStatus.baru ? 'Menunggu' : status.label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 12,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(AppSpace.radiusFull),
      ),
      child: Text(
        _label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: _foreground,
              fontSize: compact ? 11 : 11,
            ),
      ),
    );
  }
}

class UrgencyBadge extends StatelessWidget {
  const UrgencyBadge({super.key, required this.urgency, this.compact = false});

  final UrgencyLevel urgency;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (!urgency.isHigh) return const SizedBox.shrink();

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(AppSpace.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.priority_high_rounded,
            size: 13,
            color: AppColors.onErrorContainer,
          ),
          const SizedBox(width: 2),
          Text(
            urgency == UrgencyLevel.mendesak ? 'Mendesak' : urgency.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.onErrorContainer,
                ),
          ),
        ],
      ),
    );
  }
}
