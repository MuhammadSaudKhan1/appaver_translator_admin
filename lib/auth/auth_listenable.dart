import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_controller.dart';

class AuthListenable extends ChangeNotifier {
  void notify() {
    notifyListeners();
  }
}

final authListenableProvider = Provider<AuthListenable>((ref) {
  final listenable = AuthListenable();
  
  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    listenable.notify();
  });
  
  return listenable;
});
