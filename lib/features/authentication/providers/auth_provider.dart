
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum AuthStep {
  login,
  pinVerification,
  authenticated,
}

final authProvider =
    NotifierProvider<AuthNotifier, AuthStep>(
  AuthNotifier.new,
);

class AuthNotifier extends Notifier<AuthStep> {
  @override
  AuthStep build() => AuthStep.login;

  bool login(String email, String password) {
    if (email == 'admin@securemonitor.com' &&
        password == 'Admin123!') {
      state = AuthStep.pinVerification;
      return true;
    }

    return false;
  }

  bool verifyPin(String pin) {
    if (pin == '123456') {
      state = AuthStep.authenticated;
      return true;
    }

    return false;
  }

  void logout() {
    state = AuthStep.login;
  }
}
