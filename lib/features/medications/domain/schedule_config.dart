import 'dart:convert';

class ScheduleType {
  const ScheduleType._();

  static const String daily = 'daily';
  static const String intervalHours = 'interval_hours';
  static const String everyOtherDay = 'every_other_day';
  static const String weekly = 'weekly';
  static const String asNeeded = 'as_needed';

  static const List<String> all = [
    daily,
    intervalHours,
    everyOtherDay,
    weekly,
    asNeeded,
  ];

  static String label(String type) {
    switch (type) {
      case daily:
        return 'Daily';
      case intervalHours:
        return 'Every N Hours';
      case everyOtherDay:
        return 'Every Other Day';
      case weekly:
        return 'Weekly';
      case asNeeded:
        return 'As Needed';
      default:
        return type;
    }
  }
}

class ScheduleConfig {
  const ScheduleConfig({
    this.times = const ['08:00'],
    this.intervalHours = 8,
    this.weekdays = const [DateTime.monday],
  });

  /// Scheduled times of day in 24h `HH:mm` format (e.g., `["08:00", "20:00"]`).
  final List<String> times;

  /// Interval in hours when `scheduleType == 'interval_hours'`.
  final int intervalHours;

  /// Days of week (1 = Monday .. 7 = Sunday) when `scheduleType == 'weekly'`.
  final List<int> weekdays;

  factory ScheduleConfig.fromJsonString(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final rawTimes = decoded['times'];
        final times = rawTimes is List
            ? rawTimes.map((e) => e.toString()).where((e) => e.contains(':')).toList()
            : <String>['08:00'];

        final rawInterval = decoded['intervalHours'];
        final interval = rawInterval is num ? rawInterval.toInt() : 8;

        final rawWeekdays = decoded['weekdays'];
        final weekdays = rawWeekdays is List
            ? rawWeekdays
                .whereType<num>()
                .map((e) => e.toInt())
                .where((d) => d >= 1 && d <= 7)
                .toList()
            : <int>[DateTime.monday];

        return ScheduleConfig(
          times: times.isEmpty ? const ['08:00'] : times,
          intervalHours: interval > 0 ? interval : 8,
          weekdays: weekdays.isEmpty ? const [DateTime.monday] : weekdays,
        );
      }
    } catch (_) {
      // Fallback to defaults
    }
    return const ScheduleConfig();
  }

  String toJsonString() {
    return jsonEncode({
      'times': times,
      'intervalHours': intervalHours,
      'weekdays': weekdays,
    });
  }

  /// Average number of doses per day for refill prediction.
  /// Returns `0.0` for `as_needed` schedules.
  double dailyDoseRate(String scheduleType) {
    switch (scheduleType) {
      case ScheduleType.daily:
        return (times.isEmpty ? 1 : times.length).toDouble();
      case ScheduleType.intervalHours:
        return intervalHours > 0 ? 24.0 / intervalHours : 0.0;
      case ScheduleType.everyOtherDay:
        return (times.isEmpty ? 1 : times.length) / 2.0;
      case ScheduleType.weekly:
        final daysCount = weekdays.isEmpty ? 1 : weekdays.length;
        final timesCount = times.isEmpty ? 1 : times.length;
        return (daysCount * timesCount) / 7.0;
      case ScheduleType.asNeeded:
      default:
        return 0.0;
    }
  }

  /// Computes the scheduled UTC timestamps for a given calendar day (UTC date).
  List<DateTime> scheduledSlotsForUtcDay({
    required DateTime utcDay,
    required String scheduleType,
    required DateTime startDateUtc,
    DateTime? endDateUtc,
  }) {
    final dayStart = DateTime.utc(utcDay.year, utcDay.month, utcDay.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final startDay = DateTime.utc(
      startDateUtc.toUtc().year,
      startDateUtc.toUtc().month,
      startDateUtc.toUtc().day,
    );

    if (dayStart.isBefore(startDay)) return const [];
    if (endDateUtc != null) {
      final endDay = DateTime.utc(
        endDateUtc.toUtc().year,
        endDateUtc.toUtc().month,
        endDateUtc.toUtc().day,
      );
      if (dayStart.isAfter(endDay)) return const [];
    }

    switch (scheduleType) {
      case ScheduleType.asNeeded:
        return const [];

      case ScheduleType.daily:
        return _slotsFromTimes(dayStart);

      case ScheduleType.everyOtherDay:
        final diffDays = dayStart.difference(startDay).inDays;
        if (diffDays % 2 != 0) return const [];
        return _slotsFromTimes(dayStart);

      case ScheduleType.weekly:
        if (!weekdays.contains(dayStart.weekday)) return const [];
        return _slotsFromTimes(dayStart);

      case ScheduleType.intervalHours:
        if (intervalHours <= 0) return const [];
        final anchor = startDateUtc.toUtc();
        final step = Duration(hours: intervalHours);
        final slots = <DateTime>[];

        DateTime current;
        if (anchor.isBefore(dayStart)) {
          final hoursDiff = dayStart.difference(anchor).inHours;
          final stepsToSkip = hoursDiff ~/ intervalHours;
          current = anchor.add(Duration(hours: stepsToSkip * intervalHours));
          while (current.isBefore(dayStart)) {
            current = current.add(step);
          }
        } else {
          current = anchor;
        }

        while (current.isBefore(dayEnd)) {
          if (endDateUtc == null || !current.isAfter(endDateUtc.toUtc())) {
            slots.add(current);
          }
          current = current.add(step);
        }
        return slots;

      default:
        return const [];
    }
  }

  List<DateTime> _slotsFromTimes(DateTime dayStart) {
    final slots = <DateTime>[];
    for (final t in times) {
      final parts = t.split(':');
      if (parts.length != 2) continue;
      final hour = int.tryParse(parts[0]) ?? 8;
      final minute = int.tryParse(parts[1]) ?? 0;
      slots.add(
        DateTime.utc(
          dayStart.year,
          dayStart.month,
          dayStart.day,
          hour.clamp(0, 23),
          minute.clamp(0, 59),
        ),
      );
    }
    slots.sort();
    return slots;
  }
}
