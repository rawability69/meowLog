import 'package:pawlog/features/medications/domain/schedule_config.dart';

class MedicationLogic {
  const MedicationLogic._();

  /// Computes estimated days of supply remaining as `stockRemaining / dailyDoseRate`.
  /// Returns `null` when stock is not tracked or schedule is `as_needed` (rate == 0).
  static double? estimatedDaysRemaining({
    required int? stockRemaining,
    required String scheduleType,
    required String scheduleConfigJson,
  }) {
    if (stockRemaining == null) return null;
    final config = ScheduleConfig.fromJsonString(scheduleConfigJson);
    final rate = config.dailyDoseRate(scheduleType);
    if (rate <= 0) return null;
    return stockRemaining / rate;
  }

  /// Returns `true` if stock tracking is enabled and stock is at or below threshold.
  static bool isLowStock({
    required int? stockRemaining,
    required int? lowStockThreshold,
  }) {
    if (stockRemaining == null || lowStockThreshold == null) return false;
    return stockRemaining <= lowStockThreshold;
  }

  /// Pure check for double-dose risk: returns `true` if a previous `taken` dose
  /// occurred strictly within [minDoseGapMinutes] before [referenceTimeUtc].
  static bool isDoubleDoseRisk({
    required DateTime? lastTakenAtUtc,
    required DateTime referenceTimeUtc,
    required int minDoseGapMinutes,
  }) {
    if (lastTakenAtUtc == null || minDoseGapMinutes <= 0) return false;
    final diff = referenceTimeUtc.toUtc().difference(lastTakenAtUtc.toUtc());
    if (diff.isNegative) return false;
    return diff < Duration(minutes: minDoseGapMinutes);
  }
}
