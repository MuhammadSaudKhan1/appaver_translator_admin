class AppConfig {
  static const endpoint = 'https://appwrite.appsqueeze.com/v1';
  static const projectId = '698053e400249713efe6';
  static const databaseId = '69805446000be2200370';
  static const adminTeamId = '6980689f003793f7481d';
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
