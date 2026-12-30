// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'symptom_logs_dao.dart';

// ignore_for_file: type=lint
mixin _$SymptomLogsDaoMixin on DatabaseAccessor<AppDatabase> {
  $PetsTable get pets => attachedDatabase.pets;
  $SymptomLogsTable get symptomLogs => attachedDatabase.symptomLogs;
  SymptomLogsDaoManager get managers => SymptomLogsDaoManager(this);
}

class SymptomLogsDaoManager {
  final _$SymptomLogsDaoMixin _db;
  SymptomLogsDaoManager(this._db);
  $$PetsTableTableManager get pets =>
      $$PetsTableTableManager(_db.attachedDatabase, _db.pets);
  $$SymptomLogsTableTableManager get symptomLogs =>
      $$SymptomLogsTableTableManager(_db.attachedDatabase, _db.symptomLogs);
}
