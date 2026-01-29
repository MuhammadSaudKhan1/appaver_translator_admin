class AppConfig {
  static const endpoint = 'https://appwrite.appsqueeze.com/v1';
  static const projectId = '69732d45002bec00b183';
  static const databaseId = '697af6c5003a8d2addd5';
  static const adminTeamId = '697afaa5003974f1ca25';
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
