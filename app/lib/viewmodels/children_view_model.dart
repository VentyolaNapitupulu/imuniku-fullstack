import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/repository.dart';

class ChildrenViewModel extends ChangeNotifier {
  final ImunikuRepository _repo;
  ChildrenViewModel(this._repo);

  List<Child> children = [];
  bool loading = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      children = await _repo.getChildren();
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
    notifyListeners();
  }

  /// Returns an error message, or null on success.
  Future<String?> add(String name, DateTime birthDate, String gender) async {
    try {
      await _repo.addChild(name.trim(), birthDate, gender);
      await load();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
