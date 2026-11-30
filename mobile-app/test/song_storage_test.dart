import 'package:flutter_test/flutter_test.dart';
import 'package:song_book/services/drift_song_storage.dart';
import 'package:song_book/services/song_storage.dart';

void main() {
  test('фабрика отдаёт DriftSongStorage', () {
    expect(SongStorage(), isA<DriftSongStorage>());
  });
}
