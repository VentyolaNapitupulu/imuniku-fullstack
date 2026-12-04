import '../models/models.dart';
import 'api_client.dart';

String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}T00:00:00';

/// Repository: the only place that knows API paths and JSON shapes.
class ImunikuRepository {
  final ApiClient _api;
  ImunikuRepository(this._api);

  Future<void> register(String fullName, String email, String password) =>
      _api.post('/api/auth/register', {'fullName': fullName, 'email': email, 'password': password});

  Future<AuthSession> login(String email, String password) async {
    final j = await _api.post('/api/auth/login', {'email': email, 'password': password});
    final session = AuthSession.fromJson(j as Map<String, dynamic>);
    _api.token = session.token;
    return session;
  }

  void logout() => _api.token = null;

  Future<List<Child>> getChildren() async {
    final j = await _api.get('/api/children') as List;
    return j.map((e) => Child.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Child> addChild(String name, DateTime birthDate, String gender) async {
    final j = await _api.post(
        '/api/children', {'fullName': name, 'birthDate': isoDate(birthDate), 'gender': gender});
    return Child.fromJson(j as Map<String, dynamic>);
  }

  Future<List<Schedule>> getSchedules(int childId) async {
    final j = await _api.get('/api/children/$childId/schedules') as List;
    return j.map((e) => Schedule.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Completeness> getCompleteness(int childId) async =>
      Completeness.fromJson(await _api.get('/api/children/$childId/completeness') as Map<String, dynamic>);

  Future<void> completeSchedule(int scheduleId) =>
      _api.put('/api/schedules/$scheduleId/complete', {'completedDate': isoDate(DateTime.now())});

  Future<void> reschedule(int scheduleId, DateTime newDate) =>
      _api.put('/api/schedules/$scheduleId/reschedule', {'newDate': isoDate(newDate)});
}
