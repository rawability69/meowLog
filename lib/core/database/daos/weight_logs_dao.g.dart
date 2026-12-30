// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weight_logs_dao.dart';

// ignore_for_file: type=lint
mixin _$WeightLogsDaoMixin on DatabaseAccessor<AppDatabase> {
  $PetsTable get pets => attachedDatabase.pets;
  $WeightLogsTable get weightLogs => attachedDatabase.weightLogs;
  WeightLogsDaoManager get managers => WeightLogsDaoManager(this);
}

class WeightLogsDaoManager {
  final _$WeightLogsDaoMixin _db;
  WeightLogsDaoManager(this._db);
  $$PetsTableTableManager get pets =>
      $$PetsTableTableManager(_db.attachedDatabase, _db.pets);
  $$WeightLogsTableTableManager get weightLogs =>
      $$WeightLogsTableTableManager(_db.attachedDatabase, _db.weightLogs);
}
