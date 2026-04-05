import 'package:flutter/material.dart';
import '../attendance/attendance_model.dart';
import '../attendance/attendance_store.dart';
import '../staff/staff_store.dart';
import 'report_export_service.dart';
import 'report_pdf_service.dart';

class MonthlyReportScreen extends StatelessWidget {
  const MonthlyReportScreen({super.key});

  List<AttendanceModel> _getCurrentMonthRecords() {
    final now = DateTime.now();

    return AttendanceStore.attendanceRecords.where((record) {
      return record.dateTime.year == now.year &&
          record.dateTime.month == now.month;
    }).toList();
  }

  List<MonthlyStaffSummary> _buildMonthlySummary() {
    final monthRecords = _getCurrentMonthRecords();
    final summaries = <MonthlyStaffSummary>[];

    for (final staff in StaffStore.staffList) {
      final staffRecords = monthRecords
          .where((record) => record.staffId == staff.staffId)
          .toList();

      final entryCount =
          staffRecords.where((record) => record.attendanceType == 'Entry').length;
      final exitCount =
          staffRecords.where((record) => record.attendanceType == 'Exit').length;

      String status;
      if (!staff.isActive) {
        status = 'Inactive';
      } else if (entryCount == 0 && exitCount == 0) {
        status = 'No Attendance';
      } else if (entryCount == exitCount) {
        status = 'Balanced';
      } else if (entryCount > exitCount) {
        status = 'More Entries';
      } else {
        status = 'More Exits';
      }

      summaries.add(
        MonthlyStaffSummary(
          staffId: staff.staffId,
          fullName: staff.fullName,
          department: staff.department,
          isActive: staff.isActive,
          entryCount: entryCount,
          exitCount: exitCount,
          totalRecords: staffRecords.length,
          status: status,
          shiftName: staff.shiftName,
        ),
      );
    }

    return summaries;
  }

  Widget _buildTopSummary(List<MonthlyStaffSummary> summaries) {
    final activeStaff = summaries.where((item) => item.isActive).length;
    final inactiveStaff = summaries.where((item) => !item.isActive).length;
    final withAttendance =
        summaries.where((item) => item.totalRecords > 0).length;

    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _SummaryItem(label: 'Active', value: activeStaff.toString()),
            _SummaryItem(label: 'Inactive', value: inactiveStaff.toString()),
            _SummaryItem(
              label: 'With Records',
              value: withAttendance.toString(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Text(
        'No staff found.\nPlease add staff first.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }

  Widget _buildMonthlyList(List<MonthlyStaffSummary> summaries) {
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
            'Shift: ${summary.shiftName ?? "Not Assigned"}\n'
            'Entry: ${summary.entryCount}  Exit: ${summary.exitCount}\n'
            'Status: ${summary.status}',
          ),
          isThreeLine: true,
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
    final summaries = _buildMonthlySummary();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Attendance Report'),
        actions: [

          // CSV EXPORT
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: () async {
              final summaries = _buildMonthlySummary();

              if (summaries.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No monthly records to export'),
                  ),
                );
                return;
              }

              final rows = <List<dynamic>>[
                [
                  'Staff ID',
                  'Staff Name',
                  'Department',
                  'Shift',
                  'Entry Count',
                  'Exit Count',
                  'Total Records',
                  'Status',
                  'Active',
                ],
              ];

              for (final summary in summaries) {
                rows.add([
                  summary.staffId,
                  summary.fullName,
                  summary.department,
                  summary.shiftName ?? 'Not Assigned',
                  summary.entryCount,
                  summary.exitCount,
                  summary.totalRecords,
                  summary.status,
                  summary.isActive ? 'Yes' : 'No',
                ]);
              }

              await ReportExportService.exportMonthlyAttendanceCsv(
                rows: rows,
              );

              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Monthly CSV exported'),
                ),
              );
            },
          ),

          // PDF EXPORT
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            onPressed: () async {
              final summaries = _buildMonthlySummary();

              if (summaries.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No monthly records to export'),
                  ),
                );
                return;
              }

              final rows = <List<dynamic>>[
                [
                  'Staff ID',
                  'Staff Name',
                  'Department',
                  'Shift',
                  'Entry Count',
                  'Exit Count',
                  'Total Records',
                  'Status',
                  'Active',
                ],
              ];

              for (final summary in summaries) {
                rows.add([
                  summary.staffId,
                  summary.fullName,
                  summary.department,
                  summary.shiftName ?? 'Not Assigned',
                  summary.entryCount,
                  summary.exitCount,
                  summary.totalRecords,
                  summary.status,
                  summary.isActive ? 'Yes' : 'No',
                ]);
              }

              await ReportPdfService.exportMonthlyAttendancePdf(
                rows: rows,
              );

              if (!context.mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Monthly PDF exported'),
                ),
              );
            },
          ),

        ],
      ),
      body: summaries.isEmpty
          ? _buildEmptyState()
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildTopSummary(summaries),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _buildMonthlyList(summaries),
                  ),
                ],
              ),
            ),
    );
  }
}

class MonthlyStaffSummary {
  final String staffId;
  final String fullName;
  final String department;
  final bool isActive;
  final int entryCount;
  final int exitCount;
  final int totalRecords;
  final String status;
  final String? shiftName;

  MonthlyStaffSummary({
    required this.staffId,
    required this.fullName,
    required this.department,
    required this.isActive,
    required this.entryCount,
    required this.exitCount,
    required this.totalRecords,
    required this.status,
    required this.shiftName,
  });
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