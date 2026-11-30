import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import 'package:song_book/db/database.dart';

class SongEnvironment {
  final AppDatabase db;

  SongEnvironment(this.db);

  Future<void> seedSong(
    String id, {
    String title = 'Тест',
    String content = 'текст',
    int transpose = 0,
  }) async {
    await db.into(db.songRows).insert(SongRowsCompanion.insert(
          id: id,
          title: title,
          content: content,
          transpose: Value(transpose),
          updatedAt: DateTime.now(),
        ));
  }

  Future<String> ensureTag(String name) async {
    final existing = await (db.select(db.playlistRows)
          ..where((p) => p.name.equals(name)))
        .getSingleOrNull();
    if (existing != null) return existing.id;
    final id = const Uuid().v4();
    await db.into(db.playlistRows).insert(PlaylistRowsCompanion.insert(
          id: id,
          name: name,
          updatedAt: DateTime.now(),
        ));
    return id;
  }

  Future<void> addTagToSong(String songId, String tag) async {
    final playlistId = await ensureTag(tag);
    await db.into(db.playlistSongRows).insert(PlaylistSongRowsCompanion.insert(
          playlistId: playlistId,
          songId: songId,
          updatedAt: DateTime.now(),
        ));
  }
}
