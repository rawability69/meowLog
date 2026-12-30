import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/features/medications/domain/medication_logic.dart';
import 'package:pawlog/features/medications/domain/schedule_config.dart';
import 'package:pawlog/features/symptoms/domain/emergency_keyword_detector.dart';
import 'package:pawlog/features/weight/domain/weight_deviation.dart';

void main() {
  group('Refill prediction & low stock', () {
    test('calculates estimated days remaining across schedule types', () {
      // Daily 2x/day: 20 doses / 2 = 10 days
      expect(
        MedicationLogic.estimatedDaysRemaining(
          stockRemaining: 20,
          scheduleType: ScheduleType.daily,
          scheduleConfigJson: const ScheduleConfig(times: ['08:00', '20:00'])
              .toJsonString(),
        ),
        closeTo(10.0, 0.001),
      );

      // Daily 3x/day: 15 doses / 3 = 5 days
      expect(
        MedicationLogic.estimatedDaysRemaining(
          stockRemaining: 15,
          scheduleType: ScheduleType.daily,
          scheduleConfigJson:
              const ScheduleConfig(times: ['08:00', '14:00', '20:00'])
                  .toJsonString(),
        ),
        closeTo(5.0, 0.001),
      );

      // Interval every 8 hours (3/day): 12 doses / 3 = 4 days
      expect(
        MedicationLogic.estimatedDaysRemaining(
          stockRemaining: 12,
          scheduleType: ScheduleType.intervalHours,
          scheduleConfigJson:
              const ScheduleConfig(intervalHours: 8).toJsonString(),
        ),
        closeTo(4.0, 0.001),
      );

      // Every other day (0.5/day): 10 doses / 0.5 = 20 days
      expect(
        MedicationLogic.estimatedDaysRemaining(
          stockRemaining: 10,
          scheduleType: ScheduleType.everyOtherDay,
          scheduleConfigJson:
              const ScheduleConfig(times: ['09:00']).toJsonString(),
        ),
        closeTo(20.0, 0.001),
      );

      // Weekly (2 days/week, 1x/day = 2/7 per day): 4 doses -> 14 days
      expect(
        MedicationLogic.estimatedDaysRemaining(
          stockRemaining: 4,
          scheduleType: ScheduleType.weekly,
          scheduleConfigJson: const ScheduleConfig(
            times: ['09:00'],
            weekdays: [DateTime.monday, DateTime.thursday],
          ).toJsonString(),
        ),
        closeTo(14.0, 0.001),
      );

      // As needed -> null
      expect(
        MedicationLogic.estimatedDaysRemaining(
          stockRemaining: 10,
          scheduleType: ScheduleType.asNeeded,
          scheduleConfigJson: '{}',
        ),
        isNull,
      );

      // Untracked stock -> null
      expect(
        MedicationLogic.estimatedDaysRemaining(
          stockRemaining: null,
          scheduleType: ScheduleType.daily,
          scheduleConfigJson: const ScheduleConfig().toJsonString(),
        ),
        isNull,
      );
    });

    test('detects low stock threshold boundaries', () {
      expect(
        MedicationLogic.isLowStock(stockRemaining: 5, lowStockThreshold: 5),
        isTrue,
      );
      expect(
        MedicationLogic.isLowStock(stockRemaining: 3, lowStockThreshold: 5),
        isTrue,
      );
      expect(
        MedicationLogic.isLowStock(stockRemaining: 6, lowStockThreshold: 5),
        isFalse,
      );
      expect(
        MedicationLogic.isLowStock(stockRemaining: null, lowStockThreshold: 5),
        isFalse,
      );
      expect(
        MedicationLogic.isLowStock(stockRemaining: 2, lowStockThreshold: null),
        isFalse,
      );
    });
  });

  group('Double-dose pure helper', () {
    test('flags dose within minDoseGapMinutes', () {
      final t0 = DateTime.utc(2026, 2, 1, 8, 0);
      expect(
        MedicationLogic.isDoubleDoseRisk(
          lastTakenAtUtc: t0,
          referenceTimeUtc: t0.add(const Duration(minutes: 119)),
          minDoseGapMinutes: 120,
        ),
        isTrue,
      );
      expect(
        MedicationLogic.isDoubleDoseRisk(
          lastTakenAtUtc: t0,
          referenceTimeUtc: t0.add(const Duration(minutes: 120)),
          minDoseGapMinutes: 120,
        ),
        isFalse,
      );
      expect(
        MedicationLogic.isDoubleDoseRisk(
          lastTakenAtUtc: null,
          referenceTimeUtc: t0,
          minDoseGapMinutes: 120,
        ),
        isFalse,
      );
    });
  });

  group('Emergency keyword detector', () {
    test('detects all required urgent keywords case-insensitively', () {
      for (final keyword in EmergencyKeywordDetector.urgentKeywords) {
        expect(
          EmergencyKeywordDetector.isUrgent(
            symptomName: 'Possible ${keyword.toUpperCase()} episode',
          ),
          isTrue,
          reason: 'Should detect $keyword in symptomName',
        );
        expect(
          EmergencyKeywordDetector.isUrgent(
            symptomName: 'Lethargy',
            notes: 'Owner observed $keyword at home',
          ),
          isTrue,
          reason: 'Should detect $keyword in notes',
        );
      }
    });

    test('returns false for non-urgent symptoms', () {
      expect(
        EmergencyKeywordDetector.isUrgent(
          symptomName: 'Mild itching',
          notes: 'Scratched ears twice after walk',
        ),
        isFalse,
      );
    });
  });

  group('Weight >10% deviation evaluator', () {
    test('flags strictly greater than 10% gain or loss', () {
      // No previous weight
      expect(
        WeightDeviationEvaluator.evaluate(
          currentWeightKg: 10.0,
          previousWeightKg: null,
        ).hasAlert,
        isFalse,
      );

      // Exact +10% -> no alert (strictly >10%)
      final exactGain = WeightDeviationEvaluator.evaluate(
        currentWeightKg: 11.0,
        previousWeightKg: 10.0,
      );
      expect(exactGain.hasAlert, isFalse);
      expect(exactGain.percentChange, closeTo(10.0, 0.001));

      // Exact -10% -> no alert
      final exactLoss = WeightDeviationEvaluator.evaluate(
        currentWeightKg: 9.0,
        previousWeightKg: 10.0,
      );
      expect(exactLoss.hasAlert, isFalse);
      expect(exactLoss.percentChange, closeTo(-10.0, 0.001));

      // +11% -> alert
      final highGain = WeightDeviationEvaluator.evaluate(
        currentWeightKg: 11.1,
        previousWeightKg: 10.0,
      );
      expect(highGain.hasAlert, isTrue);
      expect(highGain.percentChange, closeTo(11.0, 0.001));

      // -15% -> alert
      final highLoss = WeightDeviationEvaluator.evaluate(
        currentWeightKg: 8.5,
        previousWeightKg: 10.0,
      );
      expect(highLoss.hasAlert, isTrue);
      expect(highLoss.percentChange, closeTo(-15.0, 0.001));

      // +5% -> no alert
      expect(
        WeightDeviationEvaluator.evaluate(
          currentWeightKg: 10.5,
          previousWeightKg: 10.0,
        ).hasAlert,
        isFalse,
      );
    });
  });
}
