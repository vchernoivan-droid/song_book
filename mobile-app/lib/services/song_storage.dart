import '../db/database.dart';
import '../models/song.dart';
import 'drift_song_storage.dart';

abstract class SongStorage {
  factory SongStorage() => DriftSongStorage(appDatabase());

  Future<List<Song>> listSongs();

  /// Создаёт или перезаписывает песню. [oldFileName] передаём при
  /// редактировании существующей. Возвращает итоговое имя.
  Future<String> writeSong({
    required String desiredTitle,
    required String content,
    String? oldFileName,
  });

  Future<void> deleteSong(String fileName);

  /// Один раз при первом запуске добавляет пример.
  Future<void> seedIfFirstRun();
}
