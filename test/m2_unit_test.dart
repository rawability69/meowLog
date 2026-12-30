import 'package:flutter_test/flutter_test.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/features/medications/domain/adherence_calculator.dart';
import 'package:pawlog/features/medications/domain/notification_service.dart';
import 'package:pawlog/features/medications/domain/schedule_config.dart';
import 'package:pawlog/features/pets/domain/emergency_qr_formatter.dart';

void main() {
  group('EmergencyQrFormatter', () {
    test('formats pet profile and active-only medications into plain text', () {
      final pet = Pet(
        id: 'pet-1',
        name: 'Luna',
        species: 'dog',
        breed: 'Border Collie',
        birthDate: DateTime.utc(2022, 5, 1),
        weightKg: 15.2,
        microchipId: '985112000123456',
        allergiesJson: '["Chicken","Beef"]',
        conditionsJson: '["Epilepsy"]',
        vetName: 'Dr. Rivera',
        vetPhone: '+1-555-0199',
        createdAtUtc: DateTime.utc(2026, 1, 1),
      );

      final activeMed = Medication(
        id: 'med-1',
        petId: 'pet-1',
        name: 'Keppra',
        dosage: '250mg',
        scheduleType: ScheduleType.daily,
        scheduleConfigJson: '{"times":["08:00","20:00"]}',
        startDateUtc: DateTime.utc(2026, 1, 1),
        endDateUtc: null,
        stockRemaining: 20,
        lowStockThreshold: 5,
        minDoseGapMinutes: 120,
        allowSnooze: true,
        isActive: true,
        notes: null,
      );

      final inactiveMed = activeMed.copyWith(
        id: 'med-2',
        name: 'OldMed',
        dosage: '50mg',
        isActive: false,
      );

      final payload = EmergencyQrFormatter.format(
        pet: pet,
        activeMedications: [activeMed, inactiveMed],
      );

      expect(payload, contains('PAWLOG EMERGENCY CARD'));
      expect(payload, contains('Pet: Luna'));
      expect(payload, contains('Species/Breed: Dog / Border Collie'));
      expect(payload, contains('Microchip: 985112000123456'));
      expect(payload, contains('Allergies: Chicken, Beef'));
      expect(payload, contains('Conditions: Epilepsy'));
      expect(payload, contains('Active Meds: Keppra (250mg)'));
      expect(payload, isNot(contains('OldMed')));
      expect(payload, contains('Vet: Dr. Rivera'));
      expect(payload, contains('Vet Phone: +1-555-0199'));
    });

    test('formats age accurately for years and months', () {
      final now = DateTime.utc(2026, 6, 15);
      expect(
        EmergencyQrFormatter.formatAge(DateTime.utc(2024, 3, 10), nowUtc: now),
        '2 yr 3 mo',
      );
      expect(
        EmergencyQrFormatter.formatAge(DateTime.utc(2026, 2, 1), nowUtc: now),
        '4 mo',
      );
      expect(EmergencyQrFormatter.formatAge(null, nowUtc: now), 'Unknown age');
    });
  });

  group('AdherenceCalculator', () {
    test('computes 30-day grid, statuses, streak, and adherence percentage', () {
      final today = DateTime.utc(2026, 6, 30);
      final med = Medication(
        id: 'med-1',
        petId: 'pet-1',
        name: 'Keppra',
        dosage: '250mg',
        scheduleType: ScheduleType.daily,
        scheduleConfigJson: const ScheduleConfig(times: ['08:00', '20:00'])
            .toJsonString(),
        startDateUtc: DateTime.utc(2026, 6, 26),
        endDateUtc: null,
        stockRemaining: 10,
        lowStockThreshold: 4,
        minDoseGapMinutes: 120,
        allowSnooze: true,
        isActive: true,
        notes: null,
      );

      // Days scheduled: Jun 26, 27, 28, 29, 30 (5 days x 2 doses = 10 scheduled)
      // Jun 26: 0/2 -> missed
      // Jun 27: 1/2 -> partial
      // Jun 28: 2/2 -> allTaken
      // Jun 29: 2/2 -> allTaken
      // Jun 30 (today): 0/2 -> missed (today incomplete grace keeps 2-day streak)
      ReminderLog takenLog(int day, int hour) => ReminderLog(
            id: 'log-$day-$hour',
            medicationId: 'med-1',
            petId: 'pet-1',
            scheduledAtUtc: DateTime.utc(2026, 6, day, hour),
            actionAtUtc: DateTime.utc(2026, 6, day, hour),
            status: 'taken',
            note: null,
          );

      final summary = AdherenceCalculator.calculate(
        medications: [med],
        logs: [
          takenLog(27, 8),
          takenLog(28, 8),
          takenLog(28, 20),
          takenLog(29, 8),
          takenLog(29, 20),
        ],
        todayUtc: today,
      );

      expect(summary.days.length, 30);
      expect(summary.totalScheduled, 10);
      expect(summary.totalTaken, 5);
      expect(summary.adherencePercent, closeTo(50.0, 0.01));
      expect(summary.streakDays, 2);

      // Last 5 days in the 30-day list (indices 25..29)
      expect(summary.days[24].status, DayAdherenceStatus.noSchedule);
      expect(summary.days[25].status, DayAdherenceStatus.missed);
      expect(summary.days[26].status, DayAdherenceStatus.partial);
      expect(summary.days[27].status, DayAdherenceStatus.allTaken);
      expect(summary.days[28].status, DayAdherenceStatus.allTaken);
      expect(summary.days[29].status, DayAdherenceStatus.missed);
    });
  });

  group('NoOpNotificationService', () {
    test('records scheduled dose and snooze calls and cancellations', () async {
      final service = NoOpNotificationService();
      await service.initialize();
      await service.scheduleDoseReminder(
        notificationId: 42,
        title: 'Med',
        body: 'Give 1 pill',
        scheduledAtUtc: DateTime.utc(2026, 7, 1, 8),
      );
      await service.scheduleSnoozeReminder(
        notificationId: 43,
        title: 'Snoozed',
        body: 'Give 1 pill',
      );
      await service.cancelNotification(42);

      expect(service.scheduledCalls.length, 2);
      expect(service.scheduledCalls[0].isSnooze, isFalse);
      expect(service.scheduledCalls[1].isSnooze, isTrue);
      expect(service.cancelledIds, [42]);
    });
  });
}
