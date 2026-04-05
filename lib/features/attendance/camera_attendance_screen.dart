import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../staff/staff_model.dart';
import 'attendance_model.dart';
import 'attendance_store.dart';

class CameraAttendanceScreen extends StatefulWidget {
  final List<StaffModel> staffList;
  final String attendanceType; // Entry or Exit

  const CameraAttendanceScreen({
    super.key,
    required this.staffList,
    required this.attendanceType,
  });

  @override
  State<CameraAttendanceScreen> createState() => _CameraAttendanceScreenState();
}

class _CameraAttendanceScreenState extends State<CameraAttendanceScreen> {
  final List<AttendanceModel> _attendanceRecords =
      AttendanceStore.attendanceRecords;

  final ImagePicker _imagePicker = ImagePicker();

  XFile? _capturedImage;
  StaffModel? _selectedStaff;
  bool _isCapturing = false;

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

    if (_capturedImage == null) {
      return 'Please capture a photo first';
    }

    if (!_selectedStaff!.isActive) {
      return 'Inactive staff cannot mark attendance';
    }

    final todayRecords = _getTodayStaffRecords(_selectedStaff!.staffId);

    final hasEntry =
        todayRecords.any((record) => record.attendanceType == 'Entry');
    final hasExit =
        todayRecords.any((record) => record.attendanceType == 'Exit');

    if (widget.attendanceType == 'Entry' && hasEntry) {
      return 'Entry already marked for today';
    }

    if (widget.attendanceType == 'Exit' && !hasEntry) {
      return 'Cannot mark exit before entry';
    }

    if (widget.attendanceType == 'Exit' && hasExit) {
      return 'Exit already marked for today';
    }

    return null;
  }

  Future<void> _capturePhoto() async {
    try {
      setState(() {
        _isCapturing = true;
      });

      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
      );

      if (!mounted) return;

      setState(() {
        _capturedImage = image;
        _isCapturing = false;
      });

      if (image != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${widget.attendanceType} photo captured'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isCapturing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Camera error: $e'),
        ),
      );
    }
  }

  Future<void> _saveCameraAttendance() async {
    final validationMessage = _validateAttendance();

    if (validationMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationMessage)),
      );
      return;
    }

    final record = AttendanceModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      staffId: _selectedStaff!.staffId,
      staffName: _selectedStaff!.fullName,
      department: _selectedStaff!.department,
      dateTime: DateTime.now(),
      attendanceType: widget.attendanceType,
      method: 'Camera',
      reason: 'Real camera capture success',
    );

    setState(() {
      _attendanceRecords.insert(0, record);
      _selectedStaff = null;
      _capturedImage = null;
    });

    await AttendanceStore.saveAttendance();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${record.attendanceType} saved for ${record.staffName} by camera',
        ),
      ),
    );
  }

  Widget _buildPreviewCard() {
    return Card(
      elevation: 3,
      child: Container(
        width: double.infinity,
        height: 260,
        alignment: Alignment.center,
        child: _capturedImage == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.camera_alt_outlined, size: 72),
                  const SizedBox(height: 16),
                  Text(
                    'No photo captured yet',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.attendanceType == 'Entry'
                        ? 'Capture entry photo'
                        : 'Capture exit photo',
                  ),
                ],
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_capturedImage!.path),
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: 260,
                ),
              ),
      ),
    );
  }

  Widget _buildSelectionCard() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<StaffModel>(
              initialValue: _selectedStaff,
              decoration: const InputDecoration(
                labelText: 'Select Staff After Capture',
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
              onChanged: _capturedImage == null
                  ? null
                  : (value) {
                      setState(() {
                        _selectedStaff = value;
                      });
                    },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _capturedImage == null ? null : _saveCameraAttendance,
                icon: const Icon(Icons.save),
                label: Text('Save ${widget.attendanceType}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasStaff = widget.staffList.any((staff) => staff.isActive);

    return Scaffold(
      appBar: AppBar(
        title: Text('Camera ${widget.attendanceType}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: hasStaff
            ? Column(
                children: [
                  _buildPreviewCard(),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isCapturing ? null : _capturePhoto,
                      icon: const Icon(Icons.camera),
                      label: Text(
                        _isCapturing
                            ? 'Opening Camera...'
                            : 'Capture ${widget.attendanceType}',
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildSelectionCard(),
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