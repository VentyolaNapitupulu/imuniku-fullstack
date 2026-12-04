import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../services/repository.dart';

class ScheduleViewModel extends ChangeNotifier {
  final ImunikuRepository _repo;
  final int childId;
  ScheduleViewModel(this._repo, this.childId);

  List<Schedule> schedules = [];
  Completeness? completeness;
  bool loading = false;
  String? error;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      schedules = await _repo.getSchedules(childId);
      completeness = await _repo.getCompleteness(childId);
    } on ApiException catch (e) {
      error = e.message;
    }
    loading = false;
    notifyListeners();
  }

  /// Returns an error message, or null on success.
  Future<String?> complete(int scheduleId) => _change(() => _repo.completeSchedule(scheduleId));

  Future<String?> reschedule(int scheduleId, DateTime date) =>
      _change(() => _repo.reschedule(scheduleId, date));

  Future<String?> _change(Future<void> Function() action) async {
    try {
      await action();
      await load();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }
}
