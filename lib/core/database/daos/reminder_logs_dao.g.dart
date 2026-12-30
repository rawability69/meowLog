// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_logs_dao.dart';

// ignore_for_file: type=lint
mixin _$ReminderLogsDaoMixin on DatabaseAccessor<AppDatabase> {
  $PetsTable get pets => attachedDatabase.pets;
  $MedicationsTable get medications => attachedDatabase.medications;
  $ReminderLogsTable get reminderLogs => attachedDatabase.reminderLogs;
  ReminderLogsDaoManager get managers => ReminderLogsDaoManager(this);
}

class ReminderLogsDaoManager {
  final _$ReminderLogsDaoMixin _db;
  ReminderLogsDaoManager(this._db);
  $$PetsTableTableManager get pets =>
      $$PetsTableTableManager(_db.attachedDatabase, _db.pets);
  $$MedicationsTableTableManager get medications =>
      $$MedicationsTableTableManager(_db.attachedDatabase, _db.medications);
  $$ReminderLogsTableTableManager get reminderLogs =>
      $$ReminderLogsTableTableManager(_db.attachedDatabase, _db.reminderLogs);
}
