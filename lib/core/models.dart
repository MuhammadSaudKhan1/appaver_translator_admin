class AdsConfiguration {
  final String id;
  final String adFormat;
  final String name;
  final String type;
  final List<String> keys;
  final bool isEnable;
  final String createdAt;
  final String updatedAt;
  AdsConfiguration({
    required this.id,
    required this.adFormat,
    required this.name,
    required this.type,
    required this.keys,
    required this.isEnable,
    required this.createdAt,
    required this.updatedAt,
  });
  factory AdsConfiguration.fromJson(Map<String, dynamic> json) {
    return AdsConfiguration(
      id: json['\$id'] as String,
      adFormat: json['ad_format'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      keys: (json['key'] as List).map((e) => e.toString()).toList(),
      isEnable: json['is_enable'] as bool,
      createdAt: json['\$createdAt'] as String,
      updatedAt: json['\$updatedAt'] as String,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'ad_format': adFormat,
      'name': name,
      'type': type,
      'key': keys,
      'is_enable': isEnable,
    };
  }
}

class AppConfigModel {
  final String id;
  final int appVersion;
  final int adDurationMs;
  final bool isAllAdEnable;
  final bool updateCompulsory;
  final String updateUrl;
  AppConfigModel({
    required this.id,
    required this.appVersion,
    required this.adDurationMs,
    required this.isAllAdEnable,
    required this.updateCompulsory,
    required this.updateUrl,
  });
  factory AppConfigModel.fromJson(Map<String, dynamic> json) {
    return AppConfigModel(
      id: json['\$id'] as String,
      appVersion: json['app_version'] as int,
      adDurationMs: json['ad_duration'] as int,
      isAllAdEnable: json['is_all_ad_enable'] as bool,
      updateCompulsory: json['update_compulsory'] as bool,
      updateUrl: json['update_url'] as String,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'app_version': appVersion,
      'ad_duration': adDurationMs,
      'is_all_ad_enable': isAllAdEnable,
      'update_compulsory': updateCompulsory,
      'update_url': updateUrl,
    };
  }
}

class DatabaseVersionModel {
  final String id;
  final int version;
  final String updatedAt;
  DatabaseVersionModel({required this.id, required this.version, required this.updatedAt});
  factory DatabaseVersionModel.fromJson(Map<String, dynamic> json) {
    return DatabaseVersionModel(
      id: json['\$id'] as String,
      version: json['version'] as int,
      updatedAt: json['\$updatedAt'] as String,
    );
  }
  Map<String, dynamic> toJson() {
    return {'version': version};
  }
}

class DictionaryWord {
  final String id;
  final String words;
  DictionaryWord({required this.id, required this.words});
  factory DictionaryWord.fromJson(Map<String, dynamic> json) {
    return DictionaryWord(
      id: json['\$id'] as String,
      words: json['words'] as String,
    );
  }
  Map<String, dynamic> toJson() {
    return {'words': words};
  }
}

class PaginatedResponse<T> {
  final List<T> items;
  final int total;
  PaginatedResponse({required this.items, required this.total});
}
