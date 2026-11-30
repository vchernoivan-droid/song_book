import 'package:flutter_test/flutter_test.dart';
import 'package:song_book/services/base_tag_store.dart';
import 'package:song_book/services/drift_tag_store.dart';

void main() {
  test('фабрика отдаёт DriftTagStore', () {
    expect(BaseTagStore(), isA<DriftTagStore>());
  });
}
