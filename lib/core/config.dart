class AppConfig {
  static const endpoint = String.fromEnvironment('APPWRITE_ENDPOINT',
      defaultValue: 'https://appwrite.appsqueeze.com/v1');
  static const projectId = String.fromEnvironment('APPWRITE_PROJECT_ID',
      defaultValue: '69732d45002bec00b183');
  static const databaseId = String.fromEnvironment('APPWRITE_DATABASE_ID',
      defaultValue: '697af6c5003a8d2addd5');
  static const adminTeamId = String.fromEnvironment('ADMIN_TEAM_ID',
      defaultValue: '697afaa5003974f1ca25');
  static const adsCollectionId = String.fromEnvironment('ADS_COLLECTION_ID',
      defaultValue: 'ads_configurations');
  static const appConfigCollectionId = String.fromEnvironment(
      'APP_CONFIG_COLLECTION_ID',
      defaultValue: 'app_config');
  static const dbVersionCollectionId = String.fromEnvironment(
      'DB_VERSION_COLLECTION_ID',
      defaultValue: 'database_version');
  static const dictionaryCollectionId = String.fromEnvironment(
      'DICTIONARY_COLLECTION_ID',
      defaultValue: 'dictionary_suggested_words');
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
