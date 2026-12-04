import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/repository.dart';

class AuthViewModel extends ChangeNotifier {
  final ImunikuRepository _repo;
  AuthViewModel(this._repo);

  AuthSession? session;
  bool loading = false;
  String? error;

  bool get isLoggedIn => session != null;

  Future<void> login(String email, String password) async {
    await _run(() async => session = await _repo.login(email.trim().toLowerCase(), password));
  }

  Future<void> register(String name, String email, String password) async {
    await _run(() async {
      await _repo.register(name.trim(), email.trim().toLowerCase(), password);
      session = await _repo.login(email.trim().toLowerCase(), password);
    });
  }

  void logout() {
    _repo.logout();
    session = null;
    notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await action();
    } on ApiException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Terjadi kesalahan. Coba lagi.';
    }
    loading = false;
    notifyListeners();
  }
}
