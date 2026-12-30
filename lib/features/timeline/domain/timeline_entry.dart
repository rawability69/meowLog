import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/weight/domain/weight_deviation.dart';

enum TimelineEntryType {
  symptom,
  medication,
  weight,
}

enum TimelineFilter {
  all,
  symptoms,
  meds,
  urgent,
  weight,
}

extension TimelineFilterLabel on TimelineFilter {
  String get label {
    switch (this) {
      case TimelineFilter.all:
        return 'All';
      case TimelineFilter.symptoms:
        return 'Symptoms';
      case TimelineFilter.meds:
        return 'Meds';
      case TimelineFilter.urgent:
        return 'Urgent';
      case TimelineFilter.weight:
        return 'Weight';
    }
  }
}

class TimelineEntry {
  const TimelineEntry({
    required this.id,
    required this.type,
    required this.timestampUtc,
    required this.isUrgent,
    this.symptom,
    this.attachments = const [],
    this.reminderLog,
    this.medication,
    this.weightLog,
    this.weightDeviation,
  });

  final String id;
  final TimelineEntryType type;
  final DateTime timestampUtc;
  final bool isUrgent;

  final SymptomLog? symptom;
  final List<Attachment> attachments;
  final ReminderLog? reminderLog;
  final Medication? medication;
  final WeightLog? weightLog;
  final WeightDeviationResult? weightDeviation;
}

class TimelineMerger {
  const TimelineMerger._();

  /// Merges symptoms, reminder logs, and weight logs into one
  /// reverse-chronological list, attaching media and computing >10% weight
  /// deviation against the immediately preceding weight log.
  static List<TimelineEntry> merge({
    required List<SymptomLog> symptoms,
    required List<Attachment> attachments,
    required List<ReminderLog> reminderLogs,
    required List<Medication> medications,
    required List<WeightLog> weightLogs,
  }) {
    final attachmentsBySymptom = <String, List<Attachment>>{};
    for (final a in attachments) {
      attachmentsBySymptom.putIfAbsent(a.symptomLogId, () => []).add(a);
    }

    final medById = <String, Medication>{
      for (final m in medications) m.id: m,
    };

    // Sort weights oldest -> newest to compute deviation against previous log.
    final ascendingWeights = List<WeightLog>.from(weightLogs)
      ..sort((a, b) => a.recordedAtUtc.compareTo(b.recordedAtUtc));

    final entries = <TimelineEntry>[];

    for (final s in symptoms) {
      entries.add(
        TimelineEntry(
          id: 'symptom:${s.id}',
          type: TimelineEntryType.symptom,
          timestampUtc: s.occurredAtUtc.toUtc(),
          isUrgent: s.isUrgent,
          symptom: s,
          attachments: attachmentsBySymptom[s.id] ?? const [],
        ),
      );
    }

    for (final r in reminderLogs) {
      entries.add(
        TimelineEntry(
          id: 'med:${r.id}',
          type: TimelineEntryType.medication,
          timestampUtc: r.actionAtUtc.toUtc(),
          isUrgent: false,
          reminderLog: r,
          medication: medById[r.medicationId],
        ),
      );
    }

    for (int i = 0; i < ascendingWeights.length; i++) {
      final current = ascendingWeights[i];
      final previous = i > 0 ? ascendingWeights[i - 1] : null;
      final deviation = WeightDeviationEvaluator.evaluate(
        currentWeightKg: current.weightKg,
        previousWeightKg: previous?.weightKg,
      );
      entries.add(
        TimelineEntry(
          id: 'weight:${current.id}',
          type: TimelineEntryType.weight,
          timestampUtc: current.recordedAtUtc.toUtc(),
          isUrgent: deviation.hasAlert,
          weightLog: current,
          weightDeviation: deviation,
        ),
      );
    }

    entries.sort((a, b) => b.timestampUtc.compareTo(a.timestampUtc));
    return entries;
  }

  static List<TimelineEntry> filter(
    List<TimelineEntry> entries,
    TimelineFilter filter,
  ) {
    switch (filter) {
      case TimelineFilter.all:
        return entries;
      case TimelineFilter.symptoms:
        return entries
            .where((e) => e.type == TimelineEntryType.symptom)
            .toList();
      case TimelineFilter.meds:
        return entries
            .where((e) => e.type == TimelineEntryType.medication)
            .toList();
      case TimelineFilter.urgent:
        return entries.where((e) => e.isUrgent).toList();
      case TimelineFilter.weight:
        return entries
            .where((e) => e.type == TimelineEntryType.weight)
            .toList();
    }
  }
}
