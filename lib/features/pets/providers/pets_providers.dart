import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/providers/database_providers.dart';
import 'package:pawlog/core/utils/json_list_codec.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

final petsStreamProvider = StreamProvider<List<Pet>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.petsDao.watchAllPets();
});

class SelectedPetIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? petId) {
    state = petId;
  }
}

final selectedPetIdProvider =
    NotifierProvider<SelectedPetIdNotifier, String?>(SelectedPetIdNotifier.new);

final activePetProvider = Provider<Pet?>((ref) {
  final pets = ref.watch(petsStreamProvider).asData?.value ?? const [];
  if (pets.isEmpty) return null;
  final selectedId = ref.watch(selectedPetIdProvider);
  if (selectedId != null) {
    for (final pet in pets) {
      if (pet.id == selectedId) return pet;
    }
  }
  return pets.first;
});

final petActionsProvider = Provider<PetActions>((ref) {
  return PetActions(ref);
});

class PetActions {
  PetActions(this._ref);

  final Ref _ref;

  AppDatabase get _db => _ref.read(appDatabaseProvider);

  Future<String> createPet({
    required String name,
    required String species,
    String? breed,
    DateTime? birthDate,
    double? weightKg,
    String? microchipId,
    List<String> allergies = const [],
    List<String> conditions = const [],
    String? vetName,
    String? vetPhone,
  }) async {
    final id = _uuid.v4();
    await _db.petsDao.insertPet(
      PetsCompanion.insert(
        id: id,
        name: name.trim(),
        species: species,
        breed: Value(_nullIfBlank(breed)),
        birthDate: Value(birthDate?.toUtc()),
        weightKg: Value(weightKg),
        microchipId: Value(_nullIfBlank(microchipId)),
        allergiesJson: Value(JsonListCodec.encode(allergies)),
        conditionsJson: Value(JsonListCodec.encode(conditions)),
        vetName: Value(_nullIfBlank(vetName)),
        vetPhone: Value(_nullIfBlank(vetPhone)),
        createdAtUtc: DateTime.now().toUtc(),
      ),
    );
    _ref.read(selectedPetIdProvider.notifier).select(id);
    return id;
  }

  Future<void> updatePet({
    required String id,
    required String name,
    required String species,
    String? breed,
    DateTime? birthDate,
    double? weightKg,
    String? microchipId,
    List<String> allergies = const [],
    List<String> conditions = const [],
    String? vetName,
    String? vetPhone,
  }) async {
    await _db.petsDao.updatePet(
      PetsCompanion(
        id: Value(id),
        name: Value(name.trim()),
        species: Value(species),
        breed: Value(_nullIfBlank(breed)),
        birthDate: Value(birthDate?.toUtc()),
        weightKg: Value(weightKg),
        microchipId: Value(_nullIfBlank(microchipId)),
        allergiesJson: Value(JsonListCodec.encode(allergies)),
        conditionsJson: Value(JsonListCodec.encode(conditions)),
        vetName: Value(_nullIfBlank(vetName)),
        vetPhone: Value(_nullIfBlank(vetPhone)),
      ),
    );
  }

  Future<void> deletePet(String id) async {
    await _db.petsDao.deletePet(id);
    if (_ref.read(selectedPetIdProvider) == id) {
      _ref.read(selectedPetIdProvider.notifier).select(null);
    }
  }

  String? _nullIfBlank(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }
}
