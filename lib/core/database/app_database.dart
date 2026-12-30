import 'package:drift/drift.dart';
import 'package:pawlog/core/database/daos/attachments_dao.dart';
import 'package:pawlog/core/database/daos/medications_dao.dart';
import 'package:pawlog/core/database/daos/pets_dao.dart';
import 'package:pawlog/core/database/daos/reminder_logs_dao.dart';
import 'package:pawlog/core/database/daos/symptom_logs_dao.dart';
import 'package:pawlog/core/database/daos/weight_logs_dao.dart';
import 'package:pawlog/core/database/database_connection.dart';
import 'package:pawlog/core/database/tables/attachments_table.dart';
import 'package:pawlog/core/database/tables/medications_table.dart';
import 'package:pawlog/core/database/tables/pets_table.dart';
import 'package:pawlog/core/database/tables/reminder_logs_table.dart';
import 'package:pawlog/core/database/tables/symptom_logs_table.dart';
import 'package:pawlog/core/database/tables/weight_logs_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Pets,
    Medications,
    ReminderLogs,
    SymptomLogs,
    Attachments,
    WeightLogs,
  ],
  daos: [
    PetsDao,
    MedicationsDao,
    ReminderLogsDao,
    SymptomLogsDao,
    AttachmentsDao,
    WeightLogsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? openLocalDatabaseConnection());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
