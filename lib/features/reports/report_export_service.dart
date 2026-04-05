import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../attendance/attendance_model.dart';

class ReportExportService {
  static Future<void> exportDailyAttendanceCsv({
    required List<AttendanceModel> records,
  }) async {
    final rows = <List<dynamic>>[
      [
        'Staff ID',
        'Staff Name',
        'Department',
        'Shift',
        'Shift Date',
        'Attendance Type',
        'Method',
        'Reason',
        'Date Time',
      ],
    ];

    for (final record in records) {
      rows.add([
        record.staffId,
        record.staffName,
        record.department,
        record.shiftName ?? 'Not Assigned',
        record.shiftDate ?? '-',
        record.attendanceType,
        record.method,
        record.reason,
        record.dateTime.toString(),
      ]);
    }

    final csvData = csv.encode(rows);

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/daily_attendance_${DateTime.now().millisecondsSinceEpoch}.csv',
    );

    await file.writeAsString(csvData);

    await SharePlus.instance.share(
      ShareParams(
        text: 'Daily Attendance Report',
        files: [XFile(file.path)],
      ),
    );
  }

  static Future<void> exportMonthlyAttendanceCsv({
    required List<List<dynamic>> rows,
  }) async {
    final csvData = csv.encode(rows);

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/monthly_attendance_${DateTime.now().millisecondsSinceEpoch}.csv',
    );

    await file.writeAsString(csvData);

    await SharePlus.instance.share(
      ShareParams(
        text: 'Monthly Attendance Report',
        files: [XFile(file.path)],
      ),
    );
  }
}