import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/features/medications/providers/medications_providers.dart';
import 'package:pawlog/features/pets/providers/pets_providers.dart';
import 'package:pawlog/features/symptoms/domain/emergency_keyword_detector.dart';
import 'package:pawlog/features/symptoms/domain/media_picker_service.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

final mediaPickerServiceProvider = Provider<MediaPickerService>((ref) {
  return ImagePickerMediaService();
});

final activePetSymptomsProvider = StreamProvider<List<SymptomLog>>((ref) {
  final pet = ref.watch(activePetProvider);
  if (pet == null) return Stream.value(const []);
  final db = ref.watch(appDatabaseProvider);
  return db.symptomLogsDao.watchSymptomsForPet(pet.id);
});

final allAttachmentsProvider = StreamProvider<List<Attachment>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.attachments).watch();
});

final symptomActionsProvider = Provider<SymptomActions>((ref) {
  return SymptomActions(ref);
});

class SymptomActions {
  SymptomActions(this._ref);

  final Ref _ref;

  AppDatabase get _db => _ref.read(appDatabaseProvider);
  DateTime _nowUtc() => _ref.read(clockProvider)().toUtc();

  Future<String> logSymptom({
    required String petId,
    required String templateType,
    required String symptomName,
    required int severity,
    required String trend,
    bool isRecurring = false,
    bool manualUrgent = false,
    double? numericValue,
    String? numericUnit,
    DateTime? occurredAtUtc,
    DateTime? endedAtUtc,
    String? notes,
    List<PickedMedia> attachments = const [],
  }) async {
    final trimmedName = symptomName.trim();
    final trimmedNotes = _nullIfBlank(notes);
    final detectedUrgent = EmergencyKeywordDetector.isUrgent(
      symptomName: trimmedName,
      notes: trimmedNotes,
    );
    final isUrgent = manualUrgent || detectedUrgent;
    final id = _uuid.v4();
    final now = _nowUtc();

    await _db.transaction(() async {
      await _db.symptomLogsDao.insertSymptom(
        SymptomLogsCompanion.insert(
          id: id,
          petId: petId,
          templateType: templateType,
          symptomName: trimmedName,
          severity: severity.clamp(1, 5),
          trend: trend,
          isRecurring: Value(isRecurring),
          isUrgent: Value(isUrgent),
          numericValue: Value(numericValue),
          numericUnit: Value(_nullIfBlank(numericUnit)),
          occurredAtUtc: (occurredAtUtc ?? now).toUtc(),
          endedAtUtc: Value(endedAtUtc?.toUtc()),
          notes: Value(trimmedNotes),
        ),
      );

      for (final media in attachments) {
        await _db.attachmentsDao.insertAttachment(
          AttachmentsCompanion.insert(
            id: _uuid.v4(),
            symptomLogId: id,
            localFilePath: media.localFilePath,
            mediaType: media.mediaType,
            createdAtUtc: now,
          ),
        );
      }
    });

    return id;
  }

  Future<void> deleteSymptom(String id) async {
    await _db.symptomLogsDao.deleteSymptom(id);
  }

  String? _nullIfBlank(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }
}
