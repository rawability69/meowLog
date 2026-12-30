import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';
import 'package:pawlog/features/weight/domain/weight_deviation.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

final activePetWeightsProvider = StreamProvider<List<WeightLog>>((ref) {
  final pet = ref.watch(activePetProvider);
  if (pet == null) return Stream.value(const []);
  final db = ref.watch(appDatabaseProvider);
  return db.weightLogsDao.watchWeightsForPet(pet.id);
});

final latestWeightForActivePetProvider = Provider<WeightLog?>((ref) {
  final weights = ref.watch(activePetWeightsProvider).asData?.value ?? const [];
  if (weights.isEmpty) return null;
  return weights.first;
});

final weightActionsProvider = Provider<WeightActions>((ref) {
  return WeightActions(ref);
});

class WeightLogOutcome {
  const WeightLogOutcome({
    required this.id,
    required this.deviation,
  });

  final String id;
  final WeightDeviationResult deviation;
}

class WeightActions {
  WeightActions(this._ref);

  final Ref _ref;

  AppDatabase get _db => _ref.read(appDatabaseProvider);
  DateTime _nowUtc() => _ref.read(clockProvider)().toUtc();

  Future<WeightLogOutcome> logWeight({
    required String petId,
    required double weightKg,
    int? bcsScore,
    DateTime? recordedAtUtc,
    String? notes,
  }) async {
    final previous = await _db.weightLogsDao.getLatestWeightForPet(petId);
    final deviation = WeightDeviationEvaluator.evaluate(
      currentWeightKg: weightKg,
      previousWeightKg: previous?.weightKg,
    );

    final id = _uuid.v4();
    final timestamp = (recordedAtUtc ?? _nowUtc()).toUtc();
    final cleanedNotes =
        (notes == null || notes.trim().isEmpty) ? null : notes.trim();

    await _db.transaction(() async {
      await _db.weightLogsDao.insertWeightLog(
        WeightLogsCompanion.insert(
          id: id,
          petId: petId,
          weightKg: weightKg,
          bcsScore: Value(bcsScore?.clamp(1, 9)),
          recordedAtUtc: timestamp,
          notes: Value(cleanedNotes),
        ),
      );
      await _db.petsDao.updatePet(
        PetsCompanion(
          id: Value(petId),
          weightKg: Value(weightKg),
        ),
      );
    });

    return WeightLogOutcome(id: id, deviation: deviation);
  }

  Future<void> deleteWeightLog(String id) async {
    await _db.weightLogsDao.deleteWeightLog(id);
  }
}
