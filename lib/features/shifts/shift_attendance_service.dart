import 'shift_model.dart';

class ShiftAttendanceDecision {
  final String status; // entry, exit, not_allowed, no_shift
  final String message;

  ShiftAttendanceDecision({
    required this.status,
    required this.message,
  });
}

class ShiftAttendanceService {
  static ShiftAttendanceDecision getDecision({
    required ShiftModel? shift,
    required DateTime now,
  }) {
    if (shift == null) {
      return ShiftAttendanceDecision(
        status: 'no_shift',
        message: 'No shift assigned',
      );
    }

    final start = _parseTime(now, shift.startTime);
    final end = _parseTime(now, shift.endTime);

    if (!shift.isOvernight) {
      final entryStart = start.subtract(const Duration(hours: 1));
      final entryEnd = start.add(const Duration(hours: 2, minutes: 30));

      final exitStart = end.subtract(const Duration(hours: 2, minutes: 30));
      final exitEnd = end.add(const Duration(hours: 2, minutes: 30));

      if (now.isAfter(entryStart) && now.isBefore(entryEnd)) {
        return ShiftAttendanceDecision(
          status: 'entry',
          message: 'Entry allowed for ${shift.name}',
        );
      }

      if (now.isAfter(exitStart) && now.isBefore(exitEnd)) {
        return ShiftAttendanceDecision(
          status: 'exit',
          message: 'Exit allowed for ${shift.name}',
        );
      }

      return ShiftAttendanceDecision(
        status: 'not_allowed',
        message: 'Outside shift attendance window',
      );
    } else {
      final overnightEnd = end.add(const Duration(days: 1));

      final entryStart = start.subtract(const Duration(hours: 1));
      final entryEnd = start.add(const Duration(hours: 3));

      final exitStart = overnightEnd.subtract(const Duration(hours: 2));
      final exitEnd = overnightEnd.add(const Duration(hours: 2));

      final adjustedNow = now.isBefore(start) ? now.add(const Duration(days: 1)) : now;

      if (adjustedNow.isAfter(entryStart) && adjustedNow.isBefore(entryEnd)) {
        return ShiftAttendanceDecision(
          status: 'entry',
          message: 'Entry allowed for ${shift.name}',
        );
      }

      if (adjustedNow.isAfter(exitStart) && adjustedNow.isBefore(exitEnd)) {
        return ShiftAttendanceDecision(
          status: 'exit',
          message: 'Exit allowed for ${shift.name}',
        );
      }

      return ShiftAttendanceDecision(
        status: 'not_allowed',
        message: 'Outside shift attendance window',
      );
    }
  }

  static DateTime _parseTime(DateTime baseDate, String hhmm) {
    final parts = hhmm.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    return DateTime(
      baseDate.year,
      baseDate.month,
      baseDate.day,
      hour,
      minute,
    );
  }

  static String getShiftDate({
    required ShiftModel? shift,
    required DateTime now,
  }) {
    if (shift == null) {
      return _formatDate(now);
    }

    if (!shift.isOvernight) {
      return _formatDate(now);
    }

    final start = _parseTime(now, shift.startTime);

    // For overnight shift:
    // If current time is after shift start (same evening), shift date = today
    // If current time is after midnight but before shift end window, shift date = previous day
    if (now.hour >= start.hour) {
      return _formatDate(now);
    } else {
      final previousDay = now.subtract(const Duration(days: 1));
      return _formatDate(previousDay);
    }
  }

  static String _formatDate(DateTime date) {
    final year = date.year.toString();
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}