import 'package:drift/drift.dart' show Value;

import '../db/database.dart';

class TransposeStore {
  final AppDatabase db;

  TransposeStore(this.db);

  Future<void> set(String id, int semitones) async {
    await (db.update(db.songRows)..where((r) => r.id.equals(id)))
        .write(SongRowsCompanion(transpose: Value(semitones)));
  }
}
