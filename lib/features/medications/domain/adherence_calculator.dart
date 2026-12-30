import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/medications/domain/schedule_config.dart';

enum DayAdherenceStatus {
  allTaken,
  partial,
  missed,
  noSchedule,
}

class DayAdherence {
  const DayAdherence({
    required this.dateUtc,
    required this.scheduledCount,
    required this.takenCount,
    required this.status,
  });

  final DateTime dateUtc;
  final int scheduledCount;
  final int takenCount;
  final DayAdherenceStatus status;
}

class AdherenceSummary {
  const AdherenceSummary({
    required this.days,
    required this.streakDays,
    required this.adherencePercent,
    required this.totalScheduled,
    required this.totalTaken,
  });

  /// Ordered oldest -> newest (length = [windowDays], default 30).
  final List<DayAdherence> days;

  /// Consecutive scheduled days with `allTaken` status.
  final int streakDays;

  /// Overall adherence percentage across the window (0..100).
  final double adherencePercent;

  final int totalScheduled;
  final int totalTaken;
}

class AdherenceCalculator {
  const AdherenceCalculator._();

  static AdherenceSummary calculate({
    required List<Medication> medications,
    required List<ReminderLog> logs,
    required DateTime todayUtc,
    int windowDays = 30,
  }) {
    final normalizedToday =
        DateTime.utc(todayUtc.year, todayUtc.month, todayUtc.day);
    final startDay = normalizedToday.subtract(Duration(days: windowDays - 1));

    // Index taken logs by (medicationId, utcDateKey)
    final takenByDayAndMed = <String, int>{};
    for (final log in logs) {
      if (log.status != 'taken') continue;
      final d = log.scheduledAtUtc.toUtc();
      final key = '${log.medicationId}|${d.year}-${d.month}-${d.day}';
      takenByDayAndMed[key] = (takenByDayAndMed[key] ?? 0) + 1;
    }

    final days = <DayAdherence>[];
    int totalScheduled = 0;
    int totalTaken = 0;

    for (int i = 0; i < windowDays; i++) {
      final day = startDay.add(Duration(days: i));
      int dayScheduled = 0;
      int dayTaken = 0;

      for (final med in medications) {
        if (!med.isActive) continue;
        if (med.scheduleType == ScheduleType.asNeeded) continue;

        final config = ScheduleConfig.fromJsonString(med.scheduleConfigJson);
        final slots = config.scheduledSlotsForUtcDay(
          utcDay: day,
          scheduleType: med.scheduleType,
          startDateUtc: med.startDateUtc,
          endDateUtc: med.endDateUtc,
        );
        if (slots.isEmpty) continue;

        dayScheduled += slots.length;
        final key = '${med.id}|${day.year}-${day.month}-${day.day}';
        final rawTaken = takenByDayAndMed[key] ?? 0;
        dayTaken += rawTaken > slots.length ? slots.length : rawTaken;
      }

      totalScheduled += dayScheduled;
      totalTaken += dayTaken;

      final DayAdherenceStatus status;
      if (dayScheduled == 0) {
        status = DayAdherenceStatus.noSchedule;
      } else if (dayTaken >= dayScheduled) {
        status = DayAdherenceStatus.allTaken;
      } else if (dayTaken > 0) {
        status = DayAdherenceStatus.partial;
      } else {
        status = DayAdherenceStatus.missed;
      }

      days.add(
        DayAdherence(
          dateUtc: day,
          scheduledCount: dayScheduled,
          takenCount: dayTaken,
          status: status,
        ),
      );
    }

    // Calculate consecutive-day streak walking backward from newest day.
    // If today is still incomplete (no taken logs yet or partial), do not
    // prematurely break an active streak from yesterday.
    int streak = 0;
    for (int i = days.length - 1; i >= 0; i--) {
      final day = days[i];
      if (day.status == DayAdherenceStatus.noSchedule) {
        continue;
      }
      if (day.status == DayAdherenceStatus.allTaken) {
        streak++;
      } else {
        final isToday = i == days.length - 1;
        if (isToday && streak == 0) {
          continue;
        }
        break;
      }
    }

    final double percent = totalScheduled == 0
        ? 0.0
        : ((totalTaken / totalScheduled) * 100.0).clamp(0.0, 100.0);

    return AdherenceSummary(
      days: days,
      streakDays: streak,
      adherencePercent: percent,
      totalScheduled: totalScheduled,
      totalTaken: totalTaken,
    );
  }
}
