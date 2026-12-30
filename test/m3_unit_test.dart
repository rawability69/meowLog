import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/symptoms/domain/symptom_presets.dart';
import 'package:pawlog/features/timeline/domain/timeline_entry.dart';

void main() {
  group('SymptomTemplateType presets', () {
    test('defines all 4 required presets with defaults', () {
      expect(
        SymptomTemplateType.all,
        ['general', 'epilepsy', 'diabetes', 'gi'],
      );
      expect(
        SymptomTemplateType.defaultNumericUnit(SymptomTemplateType.epilepsy),
        'seconds',
      );
      expect(
        SymptomTemplateType.defaultNumericUnit(SymptomTemplateType.diabetes),
        'mg/dL',
      );
      expect(
        SymptomTemplateType.quickSymptoms(SymptomTemplateType.gi),
        contains('Bloody stool'),
      );
    });
  });

  group('TimelineMerger', () {
    test('merges symptoms, reminder logs, and weight logs in reverse chronological order and filters cleanly', () {
      final med = Medication(
        id: 'm1',
        petId: 'p1',
        name: 'Keppra',
        dosage: '250mg',
        scheduleType: 'daily',
        scheduleConfigJson: '{}',
        startDateUtc: DateTime.utc(2026, 6, 1),
        endDateUtc: null,
        stockRemaining: 10,
        lowStockThreshold: 3,
        minDoseGapMinutes: 120,
        allowSnooze: true,
        isActive: true,
        notes: null,
      );

      final s1 = SymptomLog(
        id: 's1',
        petId: 'p1',
        templateType: 'epilepsy',
        symptomName: 'Seizure',
        severity: 5,
        trend: 'worse',
        isRecurring: true,
        isUrgent: true,
        numericValue: 45,
        numericUnit: 'seconds',
        occurredAtUtc: DateTime.utc(2026, 6, 30, 12, 0),
        endedAtUtc: null,
        notes: 'Lasted 45s',
      );

      final att = Attachment(
        id: 'a1',
        symptomLogId: 's1',
        localFilePath: '/local/seizure_clip.mp4',
        mediaType: 'video',
        createdAtUtc: DateTime.utc(2026, 6, 30, 12, 1),
      );

      final r1 = ReminderLog(
        id: 'r1',
        medicationId: 'm1',
        petId: 'p1',
        scheduledAtUtc: DateTime.utc(2026, 6, 30, 8, 0),
        actionAtUtc: DateTime.utc(2026, 6, 30, 8, 5),
        status: 'taken',
        note: null,
      );

      final w1 = WeightLog(
        id: 'w1',
        petId: 'p1',
        weightKg: 20.0,
        bcsScore: 5,
        recordedAtUtc: DateTime.utc(2026, 6, 15, 9, 0),
        notes: null,
      );

      final w2 = WeightLog(
        id: 'w2',
        petId: 'p1',
        weightKg: 17.5, // -12.5% -> >10% alert!
        bcsScore: 4,
        recordedAtUtc: DateTime.utc(2026, 6, 30, 10, 0),
        notes: 'Lost weight',
      );

      final merged = TimelineMerger.merge(
        symptoms: [s1],
        attachments: [att],
        reminderLogs: [r1],
        medications: [med],
        weightLogs: [w2, w1],
      );

      // Reverse chronological order: s1 (12:00) -> w2 (10:00) -> r1 (08:05) -> w1 (Jun 15)
      expect(merged.map((e) => e.id).toList(), [
        'symptom:s1',
        'weight:w2',
        'med:r1',
        'weight:w1',
      ]);
      expect(merged[0].attachments.length, 1);
      expect(merged[1].weightDeviation?.hasAlert, isTrue);
      expect(merged[1].isUrgent, isTrue);
      expect(merged[3].weightDeviation?.hasAlert, isFalse);

      expect(
        TimelineMerger.filter(merged, TimelineFilter.symptoms).length,
        1,
      );
      expect(TimelineMerger.filter(merged, TimelineFilter.meds).length, 1);
      expect(TimelineMerger.filter(merged, TimelineFilter.weight).length, 2);
      expect(TimelineMerger.filter(merged, TimelineFilter.urgent).length, 2);
    });
  });
}
