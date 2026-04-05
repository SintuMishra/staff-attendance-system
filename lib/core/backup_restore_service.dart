import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../features/attendance/attendance_model.dart';
import '../features/attendance/attendance_store.dart';
import '../features/shifts/shift_model.dart';
import '../features/shifts/shift_store.dart';
import '../features/staff/staff_model.dart';
import '../features/staff/staff_store.dart';

class BackupRestoreService {
  static Future<File> _getBackupFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/staff_attendance_backup.json');
  }

  static Future<void> createBackup() async {
    final file = await _getBackupFile();

    final backupData = {
      'staff': StaffStore.staffList.map((e) => e.toMap()).toList(),
      'attendance':
          AttendanceStore.attendanceRecords.map((e) => e.toMap()).toList(),
      'shifts': ShiftStore.shiftList.map((e) => e.toMap()).toList(),
      'createdAt': DateTime.now().toIso8601String(),
    };

    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(backupData),
    );

    await SharePlus.instance.share(
      ShareParams(
        text: 'Staff Attendance Backup',
        files: [XFile(file.path)],
      ),
    );
  }

  static Future<bool> restoreBackup() async {
    final result = await fp.FilePicker.pickFiles(
      type: fp.FileType.custom,
      allowedExtensions: ['json'],
    );

    if (result == null || result.files.single.path == null) {
      return false;
    }

    final file = File(result.files.single.path!);
    final content = await file.readAsString();
    final data = jsonDecode(content);

    final restoredStaff = (data['staff'] as List)
        .map((e) => StaffModel.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    final restoredAttendance = (data['attendance'] as List)
        .map((e) => AttendanceModel.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    final restoredShifts = (data['shifts'] as List)
        .map((e) => ShiftModel.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    StaffStore.staffList
      ..clear()
      ..addAll(restoredStaff);

    AttendanceStore.attendanceRecords
      ..clear()
      ..addAll(restoredAttendance);

    ShiftStore.shiftList
      ..clear()
      ..addAll(restoredShifts);

    await StaffStore.saveStaff();
    await AttendanceStore.saveAttendance();
    await ShiftStore.saveShifts();

    return true;
  }
}