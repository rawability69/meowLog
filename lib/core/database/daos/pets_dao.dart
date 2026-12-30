import 'package:drift/drift.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/database/tables/pets_table.dart';

part 'pets_dao.g.dart';

@DriftAccessor(tables: [Pets])
class PetsDao extends DatabaseAccessor<AppDatabase> with _$PetsDaoMixin {
  PetsDao(super.db);

  Stream<List<Pet>> watchAllPets() {
    return (select(pets)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAtUtc)]))
        .watch();
  }

  Future<List<Pet>> getAllPets() {
    return (select(pets)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAtUtc)]))
        .get();
  }

  Future<Pet?> getPetById(String id) {
    return (select(pets)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Stream<Pet?> watchPetById(String id) {
    return (select(pets)..where((t) => t.id.equals(id))).watchSingleOrNull();
  }

  Future<void> insertPet(PetsCompanion entry) {
    return into(pets).insert(entry);
  }

  Future<bool> updatePet(PetsCompanion entry) async {
    final rows = await (update(pets)
          ..where((t) => t.id.equals(entry.id.value)))
        .write(entry);
    return rows > 0;
  }

  Future<int> deletePet(String id) {
    return (delete(pets)..where((t) => t.id.equals(id))).go();
  }

  Future<void> updatePetWeight(String petId, double weightKg) async {
    await (update(pets)..where((t) => t.id.equals(petId))).write(
      PetsCompanion(weightKg: Value(weightKg)),
    );
  }
}
