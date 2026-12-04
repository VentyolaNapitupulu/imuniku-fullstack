class AuthSession {
  final String token;
  final String fullName;
  AuthSession({required this.token, required this.fullName});

  factory AuthSession.fromJson(Map<String, dynamic> j) =>
      AuthSession(token: j['token'] as String, fullName: j['fullName'] as String);
}

class Child {
  final int id;
  final String fullName;
  final DateTime birthDate;
  final String gender;
  Child({required this.id, required this.fullName, required this.birthDate, required this.gender});

  factory Child.fromJson(Map<String, dynamic> j) => Child(
        id: j['childId'] as int,
        fullName: j['fullName'] as String,
        birthDate: DateTime.parse(j['birthDate'] as String),
        gender: j['gender'] as String,
      );
}

class Schedule {
  final int id;
  final int childId;
  final String vaccineName;
  final String disease;
  final DateTime targetDate;
  final String status; // MENDATANG, SELESAI, TERTUNDA, TERLEWAT
  final DateTime? completedDate;

  Schedule({
    required this.id,
    required this.childId,
    required this.vaccineName,
    required this.disease,
    required this.targetDate,
    required this.status,
    this.completedDate,
  });

  factory Schedule.fromJson(Map<String, dynamic> j) => Schedule(
        id: j['scheduleId'] as int,
        childId: j['childId'] as int,
        vaccineName: j['vaccineName'] as String,
        disease: j['disease'] as String,
        targetDate: DateTime.parse(j['targetDate'] as String),
        status: j['status'] as String,
        completedDate:
            j['completedDate'] == null ? null : DateTime.parse(j['completedDate'] as String),
      );
}

class Completeness {
  final int total;
  final int completed;
  final int missed;
  final int postponed;
  final int upcoming;
  final double percent;

  Completeness({
    required this.total,
    required this.completed,
    required this.missed,
    required this.postponed,
    required this.upcoming,
    required this.percent,
  });

  factory Completeness.fromJson(Map<String, dynamic> j) => Completeness(
        total: j['totalVaccines'] as int,
        completed: j['completed'] as int,
        missed: j['missed'] as int,
        postponed: j['postponed'] as int,
        upcoming: j['upcoming'] as int,
        percent: (j['completionPercent'] as num).toDouble(),
      );
}
