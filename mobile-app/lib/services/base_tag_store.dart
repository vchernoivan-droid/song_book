import '../db/database.dart';
import 'drift_tag_store.dart';

abstract class BaseTagStore {
  factory BaseTagStore() => DriftTagStore(appDatabase());

  Future<Map<String, List<String>>> all();

  Future<List<String>> allTags();

  Future<List<String>> tagsOf(String fileName);

  Future<void> renameTag(String oldName, String newName);

  Future<void> deleteTag(String name);

  Future<void> deleteSong(String fileName);

  Future<void> setTags(String fileName, List<String> tags);
}
