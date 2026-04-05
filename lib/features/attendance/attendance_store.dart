import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'attendance_model.dart';

class AttendanceStore {
  static const String _attendanceKey = 'attendance_records';
  static final List<AttendanceModel> attendanceRecords = [];

  static Future<void> loadAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    final attendanceJson = prefs.getString(_attendanceKey);

    if (attendanceJson == null || attendanceJson.isEmpty) {
      attendanceRecords.clear();
      return;
    }

    final List<dynamic> decoded = jsonDecode(attendanceJson);
    attendanceRecords
      ..clear()
      ..addAll(
        decoded.map((item) => AttendanceModel.fromMap(item)).toList(),
      );
  }

  static Future<void> saveAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      attendanceRecords.map((record) => record.toMap()).toList(),
    );
    await prefs.setString(_attendanceKey, encoded);
  }
}