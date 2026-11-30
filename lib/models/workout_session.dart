import 'package:cloud_firestore/cloud_firestore.dart';

class WorkoutSession {
  final String id;
  final DateTime date;
  final int durationMinutes;
  final int caloriesBurned;
  final String routineId;
  final String routineTitle;

  const WorkoutSession({
    required this.id,
    required this.date,
    required this.durationMinutes,
    required this.caloriesBurned,
    required this.routineId,
    required this.routineTitle,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': Timestamp.fromDate(date),
      'durationMinutes': durationMinutes,
      'caloriesBurned': caloriesBurned,
      'routineId': routineId,
      'routineTitle': routineTitle,
    };
  }

  factory WorkoutSession.fromMap(Map<String, dynamic> map, {String? docId}) {
    DateTime parsedDate;
    final rawDate = map['date'];
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return WorkoutSession(
      id: docId ?? map['id'] ?? '',
      date: parsedDate,
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 0,
      caloriesBurned: (map['caloriesBurned'] as num?)?.toInt() ?? 0,
      routineId: map['routineId']?.toString() ?? '',
      routineTitle: map['routineTitle']?.toString() ?? '',
    );
  }
}
