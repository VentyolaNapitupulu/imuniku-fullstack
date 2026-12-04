import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/repository.dart';

class ChildrenViewModel extends ChangeNotifier {
  final ImunikuRepository _repo;
  ChildrenViewModel(this._repo);

  List<Child> children = [];
  int? selectedId;
  bool loading = false;
  String? error;

  /// The child currently shown across tabs (falls back to the first child).
  Child? get selected {
    for (final c in children) {
      if (c.id == selectedId) return c;
    }
    return children.isEmpty ? null : children.first;
  }

  void select(int id) {
    selectedId = id;
    notifyListeners();
  }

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

  /// Returns an error message, or null on success. The new child becomes selected.
  Future<String?> add(String name, DateTime birthDate, String gender) async {
    try {
      final created = await _repo.addChild(name.trim(), birthDate, gender);
      await load();
      selectedId = created.id;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}