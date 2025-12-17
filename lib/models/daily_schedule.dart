// lib/models/daily_schedule.dart

class DailySchedule {
  final DateTime date;
  final double chaptersToReview;

  final double estimatedDurationHours;

  DailySchedule({
    required this.date,
    required this.chaptersToReview,
    required this.estimatedDurationHours,
  });
}