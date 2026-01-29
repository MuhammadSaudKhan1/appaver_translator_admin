import 'package:appwrite/appwrite.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'config.dart';

final appwriteClientProvider = Provider<Client>((ref) {
  final client = Client()
      .setEndpoint(AppConfig.endpoint)
      .setProject(AppConfig.projectId);
  return client;
});

final accountProvider = Provider<Account>((ref) {
  final client = ref.read(appwriteClientProvider);
  return Account(client);
});

final databasesProvider = Provider<Databases>((ref) {
  final client = ref.read(appwriteClientProvider);
  return Databases(client);
});

final teamsProvider = Provider<Teams>((ref) {
  final client = ref.read(appwriteClientProvider);
  return Teams(client);
});
