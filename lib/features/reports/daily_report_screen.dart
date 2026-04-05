import 'package:flutter/material.dart';
import '../attendance/attendance_model.dart';
import '../attendance/attendance_store.dart';
import '../staff/staff_store.dart';
import 'report_export_service.dart';
import 'report_pdf_service.dart';

class DailyReportScreen extends StatelessWidget {
  const DailyReportScreen({super.key});

  List<AttendanceModel> _getTodayRecords() {
    final now = DateTime.now();

    return AttendanceStore.attendanceRecords.where((record) {
      return record.dateTime.year == now.year &&
          record.dateTime.month == now.month &&
          record.dateTime.day == now.day;
    }).toList();
  }

  String _formatDateTime(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year.toString();

    int hour = dateTime.hour % 12;
    if (hour == 0) hour = 12;

    final hourStr = hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$day-$month-$year $hourStr:$minute $period';
  }

  Widget _buildSummaryCard(List<AttendanceModel> records) {
    final entryCount =
        records.where((record) => record.attendanceType == 'Entry').length;
    final exitCount =
        records.where((record) => record.attendanceType == 'Exit').length;

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _SummaryItem(label: 'Total', value: records.length.toString()),
            _SummaryItem(label: 'Entry', value: entryCount.toString()),
            _SummaryItem(label: 'Exit', value: exitCount.toString()),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Center(
      child: Text(
        message,
        style: const TextStyle(fontSize: 18),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildRecordList(List<AttendanceModel> records) {
    return ListView.separated(
      itemCount: records.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final record = records[index];
        return ListTile(
          leading: CircleAvatar(
            child: Text(
              record.staffName.isNotEmpty
                  ? record.staffName[0].toUpperCase()
                  : '?',
            ),
          ),
          title: Text('${record.staffName} (${record.staffId})'),
          subtitle: Text(
            '${record.attendanceType} • ${record.method} • ${record.department}\n'
            'Shift: ${record.shiftName ?? "Not Assigned"}\n'
            '${_formatDateTime(record.dateTime)}\n'
            'Reason: ${record.reason}',
          ),
          isThreeLine: false,
          trailing: Icon(
            record.attendanceType == 'Entry' ? Icons.login : Icons.logout,
          ),
        );
      },
    );
  }

  List<StaffDailySummary> _buildStaffSummary(List<AttendanceModel> todayRecords) {
    final summaries = <StaffDailySummary>[];

    for (final staff in StaffStore.staffList) {
      final staffRecords = todayRecords
          .where((record) => record.staffId == staff.staffId)
          .toList();

      final hasEntry =
          staffRecords.any((record) => record.attendanceType == 'Entry');
      final hasExit =
          staffRecords.any((record) => record.attendanceType == 'Exit');

      DateTime? latestTime;
      if (staffRecords.isNotEmpty) {
        staffRecords.sort((a, b) => b.dateTime.compareTo(a.dateTime));
        latestTime = staffRecords.first.dateTime;
      }

      String status;
      if (!staff.isActive) {
        status = 'Inactive';
      } else if (hasEntry && hasExit) {
        status = 'Complete';
      } else if (hasEntry) {
        status = 'Entry Only';
      } else if (hasExit) {
        status = 'Exit Only';
      } else {
        status = 'Absent';
      }

      summaries.add(
        StaffDailySummary(
          staffId: staff.staffId,
          fullName: staff.fullName,
          department: staff.department,
          isActive: staff.isActive,
          hasEntry: hasEntry,
          hasExit: hasExit,
          totalRecords: staffRecords.length,
          latestTime: latestTime,
          status: status,
        ),
      );
    }

    return summaries;
  }

  Widget _buildStaffSummaryList(List<StaffDailySummary> summaries) {
    if (summaries.isEmpty) {
      return _buildEmptyState('No staff found.\nPlease add staff first.');
    }

    return ListView.separated(
      itemCount: summaries.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final summary = summaries[index];

        return ListTile(
          leading: CircleAvatar(
            child: Text(
              summary.fullName.isNotEmpty
                  ? summary.fullName[0].toUpperCase()
                  : '?',
            ),
          ),
          title: Text('${summary.fullName} (${summary.staffId})'),
          subtitle: Text(
            'Department: ${summary.department}\n'
            'Status: ${summary.status}\n'
            'Entry: ${summary.hasEntry ? "Yes" : "No"}  Exit: ${summary.hasExit ? "Yes" : "No"}\n'
            'Total Records: ${summary.totalRecords}',
          ),
          isThreeLine: false,
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                summary.isActive ? Icons.check_circle : Icons.cancel,
                color: summary.isActive ? Colors.green : Colors.red,
              ),
              const SizedBox(height: 4),
              Text('${summary.totalRecords}'),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayRecords = _getTodayRecords().reversed.toList();
    final staffSummaries = _buildStaffSummary(_getTodayRecords());

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Daily Attendance Report'),
          actions: [

            // CSV EXPORT
            IconButton(
              icon: const Icon(Icons.download),
              onPressed: () async {
                final todayRecords = _getTodayRecords();

                if (todayRecords.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No daily records to export'),
                    ),
                  );
                  return;
                }

                await ReportExportService.exportDailyAttendanceCsv(
                  records: todayRecords,
                );

                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Daily report exported'),
                  ),
                );
              },
            ),

            // PDF EXPORT
            IconButton(
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () async {
                final todayRecords = _getTodayRecords();

                if (todayRecords.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('No records to export')),
                  );
                  return;
                }

                await ReportPdfService.exportDailyAttendancePdf(
                  records: todayRecords,
                );

                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('PDF report exported'),
                  ),
                );
              },
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _buildSummaryCard(todayRecords),
              const SizedBox(height: 16),
              Expanded(
                child: TabBarView(
                  children: [
                    todayRecords.isEmpty
                        ? _buildEmptyState('No attendance records for today.')
                        : _buildRecordList(todayRecords),
                    _buildStaffSummaryList(staffSummaries),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(label),
      ],
    );
  }
}

class StaffDailySummary {
  final String staffId;
  final String fullName;
  final String department;
  final bool isActive;
  final bool hasEntry;
  final bool hasExit;
  final int totalRecords;
  final DateTime? latestTime;
  final String status;

  StaffDailySummary({
    required this.staffId,
    required this.fullName,
    required this.department,
    required this.isActive,
    required this.hasEntry,
    required this.hasExit,
    required this.totalRecords,
    required this.latestTime,
    required this.status,
  });
}