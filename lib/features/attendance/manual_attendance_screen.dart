import 'package:flutter/material.dart';
import '../staff/staff_model.dart';
import 'attendance_model.dart';
import 'attendance_store.dart';
import '../shifts/shift_store.dart';
import '../shifts/shift_attendance_service.dart';

class ManualAttendanceScreen extends StatefulWidget {
  final List<StaffModel> staffList;

  const ManualAttendanceScreen({
    super.key,
    required this.staffList,
  });

  @override
  State<ManualAttendanceScreen> createState() => _ManualAttendanceScreenState();
}

class _ManualAttendanceScreenState extends State<ManualAttendanceScreen> {
  StaffModel? _selectedStaff;
  String _attendanceType = 'Entry';
  final TextEditingController _reasonController = TextEditingController();

  final List<AttendanceModel> _attendanceRecords =
      AttendanceStore.attendanceRecords;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  List<AttendanceModel> _getTodayStaffRecords(String staffId) {
    final now = DateTime.now();
    return _attendanceRecords.where((record) {
      return record.staffId == staffId && _isSameDay(record.dateTime, now);
    }).toList();
  }

  String? _validateAttendance() {
    if (_selectedStaff == null) {
      return 'Please select a staff member';
    }

    if (!_selectedStaff!.isActive) {
      return 'Inactive staff cannot mark attendance';
    }

    if (_reasonController.text.trim().isEmpty) {
      return 'Please enter a reason';
    }

    final todayRecords = _getTodayStaffRecords(_selectedStaff!.staffId);

    final hasEntry =
        todayRecords.any((record) => record.attendanceType == 'Entry');
    final hasExit =
        todayRecords.any((record) => record.attendanceType == 'Exit');

    if (_attendanceType == 'Entry' && hasEntry) {
      return 'Entry already marked for today';
    }

    if (_attendanceType == 'Exit' && !hasEntry) {
      return 'Cannot mark exit before entry';
    }

    if (_attendanceType == 'Exit' && hasExit) {
      return 'Exit already marked for today';
    }

    return null;
  }

  void _saveManualAttendance() async {
    final validationMessage = _validateAttendance();

    if (validationMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationMessage)),
      );
      return;
    }

    final assignedShift = ShiftStore.getShiftById(_selectedStaff!.shiftId);

    final shiftDate = ShiftAttendanceService.getShiftDate(
      shift: assignedShift,
      now: DateTime.now(),
    );

    final record = AttendanceModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      staffId: _selectedStaff!.staffId,
      staffName: _selectedStaff!.fullName,
      department: _selectedStaff!.department,
      dateTime: DateTime.now(),
      attendanceType: _attendanceType,
      method: 'Manual',
      reason: _reasonController.text.trim(),
      shiftId: _selectedStaff!.shiftId,
      shiftName: _selectedStaff!.shiftName,
      shiftDate: shiftDate,
    );

    setState(() {
      _attendanceRecords.insert(0, record);
      _reasonController.clear();
      _attendanceType = 'Entry';
      _selectedStaff = null;
    });

    await AttendanceStore.saveAttendance();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${record.attendanceType} saved for ${record.staffName}',
        ),
      ),
    );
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

  Widget _buildFormCard() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<StaffModel>(
              initialValue: _selectedStaff,
              decoration: const InputDecoration(
                labelText: 'Select Staff',
                border: OutlineInputBorder(),
              ),
              items: widget.staffList
                  .where((staff) => staff.isActive)
                  .map(
                    (staff) => DropdownMenuItem(
                      value: staff,
                      child: Text('${staff.fullName} (${staff.staffId})'),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedStaff = value;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _attendanceType,
              decoration: const InputDecoration(
                labelText: 'Attendance Type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'Entry', child: Text('Entry')),
                DropdownMenuItem(value: 'Exit', child: Text('Exit')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _attendanceType = value;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reasonController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Reason',
                hintText: 'Example: Face not detected',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saveManualAttendance,
                child: const Text('Save Manual Attendance'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceList() {
    if (_attendanceRecords.isEmpty) {
      return const Center(
        child: Text(
          'No manual attendance records yet.',
          style: TextStyle(fontSize: 16),
        ),
      );
    }

    return ListView.separated(
      itemCount: _attendanceRecords.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final record = _attendanceRecords[index];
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
            '${record.attendanceType} • ${record.department}\n'
            '${_formatDateTime(record.dateTime)}\n'
            'Reason: ${record.reason}',
          ),
          isThreeLine: true,
          trailing: const Icon(Icons.edit_note),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasStaff = widget.staffList.any((staff) => staff.isActive);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manual Attendance'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: hasStaff
            ? Column(
                children: [
                  _buildFormCard(),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _buildAttendanceList(),
                  ),
                ],
              )
            : const Center(
                child: Text(
                  'No active staff available.\nPlease add staff first.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18),
                ),
              ),
      ),
    );
  }
}