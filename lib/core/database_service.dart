import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'appwrite_client.dart';
import 'config.dart';
import 'models.dart';

class DatabaseService {
  final Databases databases;
  DatabaseService(this.databases);

  Future<List<AdsConfiguration>> listAds(
      {int limit = 20, int offset = 0, String search = ''}) async {
    final queries = <String>[];
    if (search.isNotEmpty) {
      queries.add(Query.search('name', search));
    }
    queries.add(Query.limit(limit));
    queries.add(Query.offset(offset));
    final res = await databases.listDocuments(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.adsCollectionId,
        queries: queries);
    return res.documents.map((d) => AdsConfiguration.fromJson(d.data)).toList();
  }

  Future<AdsConfiguration> createAd(AdsConfiguration ad) async {
    final doc = await databases.createDocument(
      databaseId: AppConfig.databaseId,
      collectionId: AppConfig.adsCollectionId,
      documentId: ID.unique(),
      data: ad.toJson(),
    );
    return AdsConfiguration.fromJson(doc.data);
  }

  Future<AdsConfiguration> updateAd(
      String id, Map<String, dynamic> data) async {
    final doc = await databases.updateDocument(
      databaseId: AppConfig.databaseId,
      collectionId: AppConfig.adsCollectionId,
      documentId: id,
      data: data,
    );
    return AdsConfiguration.fromJson(doc.data);
  }

  Future<void> deleteAd(String id) async {
    await databases.deleteDocument(
      databaseId: AppConfig.databaseId,
      collectionId: AppConfig.adsCollectionId,
      documentId: id,
    );
  }

  Future<AppConfigModel?> getAppConfig() async {
    final res = await databases.listDocuments(
      databaseId: AppConfig.databaseId,
      collectionId: AppConfig.appConfigCollectionId,
      queries: [Query.limit(1)],
    );
    if (res.total == 0) return null;
    return AppConfigModel.fromJson(res.documents.first.data);
  }

  Future<AppConfigModel> upsertAppConfig(AppConfigModel config,
      {String? id}) async {
    if (id == null) {
      final doc = await databases.createDocument(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.appConfigCollectionId,
        documentId: ID.unique(),
        data: config.toJson(),
      );
      return AppConfigModel.fromJson(doc.data);
    } else {
      final doc = await databases.updateDocument(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.appConfigCollectionId,
        documentId: id,
        data: config.toJson(),
      );
      return AppConfigModel.fromJson(doc.data);
    }
  }

  Future<DatabaseVersionModel?> getDatabaseVersion() async {
    final res = await databases.listDocuments(
      databaseId: AppConfig.databaseId,
      collectionId: AppConfig.dbVersionCollectionId,
      queries: [Query.limit(1)],
    );
    if (res.total == 0) return null;
    return DatabaseVersionModel.fromJson(res.documents.first.data);
  }

  Future<DatabaseVersionModel> setDatabaseVersion(int version,
      {String? id}) async {
    if (id == null) {
      final doc = await databases.createDocument(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.dbVersionCollectionId,
        documentId: ID.unique(),
        data: {'version': version},
      );
      return DatabaseVersionModel.fromJson(doc.data);
    } else {
      final doc = await databases.updateDocument(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.dbVersionCollectionId,
        documentId: id,
        data: {'version': version},
      );
      return DatabaseVersionModel.fromJson(doc.data);
    }
  }

  Future<List<DictionaryWord>> listDictionary(
      {int limit = 20, int offset = 0, String search = ''}) async {
    final queries = <String>[];
    if (search.isNotEmpty) {
      queries.add(Query.search('words', search));
    }
    queries.add(Query.limit(limit));
    queries.add(Query.offset(offset));
    final res = await databases.listDocuments(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.dictionaryCollectionId,
        queries: queries);
    return res.documents.map((d) => DictionaryWord.fromJson(d.data)).toList();
  }

  Future<DictionaryWord> createDictionaryWord(String words) async {
    final doc = await databases.createDocument(
      databaseId: AppConfig.databaseId,
      collectionId: AppConfig.dictionaryCollectionId,
      documentId: ID.unique(),
      data: {'words': words},
    );
    return DictionaryWord.fromJson(doc.data);
  }

  Future<void> deleteDictionaryWord(String id) async {
    await databases.deleteDocument(
      databaseId: AppConfig.databaseId,
      collectionId: AppConfig.dictionaryCollectionId,
      documentId: id,
    );
  }
}

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  final db = ref.read(databasesProvider);
  return DatabaseService(db);
});
