class AppConfig {
  static const endpoint = 'https://appwrite.appsqueeze.com/v1';
  static const projectId = '696dd54d000fdd7ffce4';
  static const databaseId = '696dd65400133f187618';
  static const adminTeamId = '697ca9d4001582bd7f01';
  static const adsCollectionId = 'ads_configurations';
  static const appConfigCollectionId = 'app_config';
  static const dbVersionCollectionId = 'database_version';
  static const dictionaryCollectionId = 'dictionary_suggested_words';
  static bool get isConfigured =>
      endpoint.isNotEmpty &&
      projectId.isNotEmpty &&
      databaseId.isNotEmpty &&
      adminTeamId.isNotEmpty &&
      adsCollectionId.isNotEmpty &&
      appConfigCollectionId.isNotEmpty &&
      dbVersionCollectionId.isNotEmpty &&
      dictionaryCollectionId.isNotEmpty;
}
