import 'package:pawlog/core/database/app_database.dart';

class TodayDoseItem {
  const TodayDoseItem({
    required this.medication,
    required this.scheduledAtUtc,
    required this.isAsNeeded,
    this.latestLog,
    this.estimatedDaysRemaining,
    this.isLowStock = false,
  });

  final Medication medication;
  final DateTime scheduledAtUtc;
  final bool isAsNeeded;
  final ReminderLog? latestLog;
  final double? estimatedDaysRemaining;
  final bool isLowStock;

  String get statusLabel {
    final status = latestLog?.status;
    if (status == 'taken') return 'Taken';
    if (status == 'skipped') return 'Skipped';
    if (status == 'snoozed') return 'Snoozed (+15m)';
    return isAsNeeded ? 'As Needed' : 'Pending';
  }
}
