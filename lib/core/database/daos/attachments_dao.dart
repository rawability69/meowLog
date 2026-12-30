import 'package:drift/drift.dart';
import 'package:pawlog/core/database/app_database.dart';
import 'package:pawlog/core/database/tables/attachments_table.dart';

part 'attachments_dao.g.dart';

@DriftAccessor(tables: [Attachments])
class AttachmentsDao extends DatabaseAccessor<AppDatabase>
    with _$AttachmentsDaoMixin {
  AttachmentsDao(super.db);

  Stream<List<Attachment>> watchAttachmentsForSymptom(String symptomLogId) {
    return (select(attachments)
          ..where((t) => t.symptomLogId.equals(symptomLogId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAtUtc)]))
        .watch();
  }

  Future<List<Attachment>> getAttachmentsForSymptom(String symptomLogId) {
    return (select(attachments)
          ..where((t) => t.symptomLogId.equals(symptomLogId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAtUtc)]))
        .get();
  }

  Future<List<Attachment>> getAllAttachments() {
    return select(attachments).get();
  }

  Future<void> insertAttachment(AttachmentsCompanion entry) {
    return into(attachments).insert(entry);
  }

  Future<int> deleteAttachment(String id) {
    return (delete(attachments)..where((t) => t.id.equals(id))).go();
  }
}
