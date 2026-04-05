import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../attendance/attendance_model.dart';

class ReportPdfService {
  static Future<void> exportDailyAttendancePdf({
    required List<AttendanceModel> records,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(
            'Daily Attendance Report',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Staff ID',
              'Name',
              'Department',
              'Shift',
              'Type',
              'Method',
              'Date Time',
            ],
            data: records.map((record) {
              return [
                record.staffId,
                record.staffName,
                record.department,
                record.shiftName ?? 'Not Assigned',
                record.attendanceType,
                record.method,
                record.dateTime.toString(),
              ];
            }).toList(),
          ),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/daily_attendance_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );

    await file.writeAsBytes(await pdf.save());

    await SharePlus.instance.share(
      ShareParams(
        text: 'Daily Attendance PDF',
        files: [XFile(file.path)],
      ),
    );
  }

  static Future<void> exportMonthlyAttendancePdf({
    required List<List<dynamic>> rows,
  }) async {
    final pdf = pw.Document();

    final headers = rows.first.map((e) => e.toString()).toList();
    final data = rows.skip(1).map((row) {
      return row.map((e) => e.toString()).toList();
    }).toList();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (context) => [
          pw.Text(
            'Monthly Attendance Report',
            style: pw.TextStyle(
              fontSize: 20,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: data,
          ),
        ],
      ),
    );

    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/monthly_attendance_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );

    await file.writeAsBytes(await pdf.save());

    await SharePlus.instance.share(
      ShareParams(
        text: 'Monthly Attendance PDF',
        files: [XFile(file.path)],
      ),
    );
  }
}