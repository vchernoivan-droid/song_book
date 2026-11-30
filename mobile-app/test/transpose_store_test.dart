import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:song_book/db/database.dart';
import 'package:song_book/services/transpose_store.dart';

import 'song_environment.dart';

void main() {
  late AppDatabase db;
  late SongEnvironment env;
  late TransposeStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    env = SongEnvironment(db);
    store = TransposeStore(db);
  });

  tearDown(() => db.close());

  test('set пишет транспонирование в колонку песни', () async {
    await env.seedSong('guid-1', transpose: 3);

    await store.set('guid-1', 5);

    expect((await db.select(db.songRows).getSingle()).transpose, 5);
  });
}
