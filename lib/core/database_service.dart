import 'package:appwrite/appwrite.dart';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'appwrite_client.dart';
import 'config.dart';
import 'models.dart';

class DatabaseService {
  final Databases databases;
  DatabaseService(this.databases);

  DateTime _lastCall = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> _rateGate(
      [Duration minSpacing = const Duration(milliseconds: 200)]) async {
    final now = DateTime.now();
    final diff = now.difference(_lastCall);
    if (diff < minSpacing) {
      await Future.delayed(minSpacing - diff);
    }
    _lastCall = DateTime.now();
  }

  Future<T> _withRetry<T>(Future<T> Function() action,
      {int maxAttempts = 4,
      Duration initialDelay = const Duration(milliseconds: 300)}) async {
    var attempt = 0;
    var delay = initialDelay;
    final rnd = Random();
    while (true) {
      try {
        await _rateGate();
        return await action();
      } on AppwriteException catch (e) {
        if (e.code == 429 && attempt < maxAttempts - 1) {
          final jitter = Duration(milliseconds: rnd.nextInt(150));
          await Future.delayed(delay + jitter);
          attempt++;
          delay *= 2;
          if (delay > const Duration(seconds: 3)) {
            delay = const Duration(seconds: 3);
          }
          continue;
        }
        rethrow;
      } catch (_) {
        if (attempt < maxAttempts - 1) {
          final jitter = Duration(milliseconds: rnd.nextInt(150));
          await Future.delayed(delay + jitter);
          attempt++;
          delay *= 2;
          if (delay > const Duration(seconds: 3)) {
            delay = const Duration(seconds: 3);
          }
          continue;
        }
        rethrow;
      }
    }
  }

  AppConfigModel? _appConfigCache;
  DateTime? _appConfigCacheAt;
  static const _cacheTtl = Duration(seconds: 20);

  Future<PaginatedResponse<AdsConfiguration>> listAds(
      {int limit = 20, int offset = 0, String search = '', bool orderByUpdated = false}) async {
    final queries = <String>[];
    if (search.isNotEmpty) {
      queries.add(Query.search('name', search));
    }
    if (orderByUpdated) {
      queries.add(Query.orderDesc('\$updatedAt'));
    }
    queries.add(Query.limit(limit));
    queries.add(Query.offset(offset));
    final res = await _withRetry(() => databases.listDocuments(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.adsCollectionId,
        queries: queries));
    return PaginatedResponse(
      items: res.documents.map((d) => AdsConfiguration.fromJson(d.data)).toList(),
      total: res.total,
    );
  }

  Future<List<AdsConfiguration>> listAllAds() async {
    final List<AdsConfiguration> allAds = [];
    int offset = 0;
    const int limit = 100;

    while (true) {
      final res = await listAds(limit: limit, offset: offset);
      if (res.items.isEmpty) break;
      allAds.addAll(res.items);
      if (res.items.length < limit) break;
      offset += limit;
    }
    return allAds;
  }

  Future<AdsConfiguration> createAd(AdsConfiguration ad, {String? documentId}) async {
    final permissions = [
      Permission.read(Role.team(AppConfig.adminTeamId)),
      Permission.write(Role.team(AppConfig.adminTeamId)),
      Permission.update(Role.team(AppConfig.adminTeamId)),
      Permission.delete(Role.team(AppConfig.adminTeamId)),
    ];
    final doc = await _withRetry(() => databases.createDocument(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.adsCollectionId,
          documentId: documentId ?? ID.unique(),
          data: ad.toJson(),
          permissions: permissions,
        ));
    return AdsConfiguration.fromJson(doc.data);
  }

  Future<AdsConfiguration> updateAd(
      String id, Map<String, dynamic> data) async {
    final doc = await _withRetry(() => databases.updateDocument(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.adsCollectionId,
          documentId: id,
          data: data,
        ));
    return AdsConfiguration.fromJson(doc.data);
  }

  Future<void> deleteAd(String id) async {
    await _withRetry(() => databases.deleteDocument(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.adsCollectionId,
          documentId: id,
        ));
  }

  Future<AppConfigModel?> getAppConfig() async {
    if (_appConfigCache != null &&
        _appConfigCacheAt != null &&
        DateTime.now().difference(_appConfigCacheAt!) < _cacheTtl) {
      return _appConfigCache;
    }
    final res = await _withRetry(() => databases.listDocuments(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.appConfigCollectionId,
          queries: [Query.limit(1)],
        ));
    if (res.total == 0) return null;
    final model = AppConfigModel.fromJson(res.documents.first.data);
    _appConfigCache = model;
    _appConfigCacheAt = DateTime.now();
    return model;
  }

  Future<AppConfigModel> upsertAppConfig(AppConfigModel config,
      {String? id}) async {
    final permissions = [
      Permission.read(Role.team(AppConfig.adminTeamId)),
      Permission.write(Role.team(AppConfig.adminTeamId)),
      Permission.update(Role.team(AppConfig.adminTeamId)),
      Permission.delete(Role.team(AppConfig.adminTeamId)),
    ];
    if (id == null) {
      final doc = await _withRetry(() => databases.createDocument(
            databaseId: AppConfig.databaseId,
            collectionId: AppConfig.appConfigCollectionId,
            documentId: ID.unique(),
            data: config.toJson(),
            permissions: permissions,
          ));
      return AppConfigModel.fromJson(doc.data);
    } else {
      final doc = await _withRetry(() => databases.updateDocument(
            databaseId: AppConfig.databaseId,
            collectionId: AppConfig.appConfigCollectionId,
            documentId: id,
            data: config.toJson(),
          ));
      return AppConfigModel.fromJson(doc.data);
    }
  }

  DatabaseVersionModel? _dbVersionCache;
  DateTime? _dbVersionCacheAt;

  Future<DatabaseVersionModel?> getDatabaseVersion() async {
    if (_dbVersionCache != null &&
        _dbVersionCacheAt != null &&
        DateTime.now().difference(_dbVersionCacheAt!) < _cacheTtl) {
      return _dbVersionCache;
    }
    final res = await _withRetry(() => databases.listDocuments(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.dbVersionCollectionId,
          queries: [Query.limit(1)],
        ));
    if (res.total == 0) return null;
    final model = DatabaseVersionModel.fromJson(res.documents.first.data);
    _dbVersionCache = model;
    _dbVersionCacheAt = DateTime.now();
    return model;
  }

  Future<DatabaseVersionModel> setDatabaseVersion(int version,
      {String? id}) async {
    final permissions = [
      Permission.read(Role.team(AppConfig.adminTeamId)),
      Permission.write(Role.team(AppConfig.adminTeamId)),
      Permission.update(Role.team(AppConfig.adminTeamId)),
      Permission.delete(Role.team(AppConfig.adminTeamId)),
    ];
    if (id == null) {
      final doc = await _withRetry(() => databases.createDocument(
            databaseId: AppConfig.databaseId,
            collectionId: AppConfig.dbVersionCollectionId,
            documentId: ID.unique(),
            data: {'version': version},
            permissions: permissions,
          ));
      return DatabaseVersionModel.fromJson(doc.data);
    } else {
      final doc = await _withRetry(() => databases.updateDocument(
            databaseId: AppConfig.databaseId,
            collectionId: AppConfig.dbVersionCollectionId,
            documentId: id,
            data: {'version': version},
          ));
      return DatabaseVersionModel.fromJson(doc.data);
    }
  }

  Future<PaginatedResponse<DictionaryWord>> listDictionary(
      {int limit = 20, int offset = 0, String search = ''}) async {
    final queries = <String>[];
    if (search.isNotEmpty) {
      queries.add(Query.search('words', search));
    }
    queries.add(Query.limit(limit));
    queries.add(Query.offset(offset));
    final res = await _withRetry(() => databases.listDocuments(
        databaseId: AppConfig.databaseId,
        collectionId: AppConfig.dictionaryCollectionId,
        queries: queries));
    return PaginatedResponse(
      items: res.documents.map((d) => DictionaryWord.fromJson(d.data)).toList(),
      total: res.total,
    );
  }

  Future<List<DictionaryWord>> listAllDictionary() async {
    final List<DictionaryWord> allWords = [];
    int offset = 0;
    const int limit = 100;

    while (true) {
      final res = await listDictionary(limit: limit, offset: offset);
      if (res.items.isEmpty) break;
      allWords.addAll(res.items);
      if (res.items.length < limit) break;
      offset += limit;
    }
    return allWords;
  }

  Future<DictionaryWord> createDictionaryWord(String words) async {
    final permissions = [
      Permission.read(Role.team(AppConfig.adminTeamId)),
      Permission.write(Role.team(AppConfig.adminTeamId)),
      Permission.update(Role.team(AppConfig.adminTeamId)),
      Permission.delete(Role.team(AppConfig.adminTeamId)),
    ];
    final doc = await _withRetry(() => databases.createDocument(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.dictionaryCollectionId,
          documentId: ID.unique(),
          data: {'words': words},
          permissions: permissions,
        ));
    return DictionaryWord.fromJson(doc.data);
  }

  Future<void> deleteDictionaryWord(String id) async {
    await _withRetry(() => databases.deleteDocument(
          databaseId: AppConfig.databaseId,
          collectionId: AppConfig.dictionaryCollectionId,
          documentId: id,
        ));
  }
}

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  final db = ref.read(databasesProvider);
  return DatabaseService(db);
});
