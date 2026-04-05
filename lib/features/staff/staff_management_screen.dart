import 'package:flutter/material.dart';
import 'staff_model.dart';
import 'staff_store.dart';
import 'face_registration_screen.dart';
import '../shifts/shift_store.dart';
import '../shifts/shift_model.dart';
import '../attendance/attendance_store.dart';
import '../../core/session_manager.dart';

class StaffManagementScreen extends StatefulWidget {
  const StaffManagementScreen({super.key});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  final List<StaffModel> _staffList = StaffStore.staffList;
  String? _role;
  bool _loadingRole = true;
  bool get _isAdmin => _role == 'admin';

  void _openAddStaffDialog() async {
    final newStaff = await showDialog<StaffModel>(
      context: context,
      builder: (context) => const AddStaffDialog(),
    );

    if (newStaff != null) {
      setState(() {
        _staffList.add(newStaff);
      });

      await StaffStore.saveStaff();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${newStaff.fullName} added successfully'),
        ),
      );
    }
  }

  Future<void> _openAssignShiftDialog(StaffModel staff, int index) async {
    if (ShiftStore.shiftList.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add shifts first in Shift Management'),
        ),
      );
      return;
    }

    final selectedShift = await showDialog<ShiftModel>(
      context: context,
      builder: (context) => AssignShiftDialog(
        currentShiftId: staff.shiftId,
      ),
    );

    if (selectedShift != null) {
      final updatedStaff = staff.copyWith(
        shiftId: selectedShift.id,
        shiftName: selectedShift.name,
      );

      setState(() {
        _staffList[index] = updatedStaff;
      });

      await StaffStore.saveStaff();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${updatedStaff.fullName} assigned to ${selectedShift.name}',
          ),
        ),
      );
    }
  }

  void _openEditStaffDialog(StaffModel staff, int index) async {
    final updatedStaff = await showDialog<StaffModel>(
      context: context,
      builder: (context) => AddStaffDialog(existingStaff: staff),
    );

    if (updatedStaff != null) {
      setState(() {
        _staffList[index] = updatedStaff;
      });

      await StaffStore.saveStaff();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${updatedStaff.fullName} updated successfully'),
        ),
      );
    }
  }

  void _toggleStaffStatus(int index) async {
    final staff = _staffList[index];

    final updatedStaff = staff.copyWith(
      isActive: !staff.isActive,
    );

    setState(() {
      _staffList[index] = updatedStaff;
    });

    await StaffStore.saveStaff();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updatedStaff.isActive
              ? '${updatedStaff.fullName} activated'
              : '${updatedStaff.fullName} deactivated',
        ),
      ),
    );
  }

  Future<void> _confirmDeleteStaff(StaffModel staff, int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Staff Permanently'),
          content: Text(
            'Are you sure you want to permanently delete ${staff.fullName}?\n\n'
            'This will also remove all attendance records linked to this staff.\n'
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    final deletedStaffName = staff.fullName;
    final deletedStaffId = staff.staffId;

    setState(() {
      _staffList.removeAt(index);

      AttendanceStore.attendanceRecords.removeWhere(
        (record) => record.staffId == deletedStaffId,
      );
    });

    await StaffStore.saveStaff();
    await AttendanceStore.saveAttendance();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$deletedStaffName deleted permanently with related attendance history',
        ),
      ),
    );
  }

  void _showStaffActions(StaffModel staff, int index) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.face),
                title: const Text('Register Face'),
                onTap: () async {
                  Navigator.pop(context);

                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FaceRegistrationScreen(
                        staff: staff,
                        staffIndex: index,
                      ),
                    ),
                  );

                  if (!mounted) return;
                  setState(() {});
                },
              ),
              ListTile(
                leading: const Icon(Icons.schedule),
                title: const Text('Assign Shift'),
                onTap: () async {
                  Navigator.pop(context);
                  await _openAssignShiftDialog(staff, index);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit Staff'),
                onTap: () {
                  Navigator.pop(context);
                  _openEditStaffDialog(staff, index);
                },
              ),
              ListTile(
                leading: Icon(
                  staff.isActive ? Icons.block : Icons.check_circle,
                ),
                title: Text(
                  staff.isActive ? 'Deactivate Staff' : 'Activate Staff',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _toggleStaffStatus(index);
                },
              ),
              if (_isAdmin)
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text(
                    'Delete Staff Permanently',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDeleteStaff(staff, index);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Text(
        'No staff added yet.\nClick + to add staff.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }

  Widget _buildStaffList() {
    return ListView.separated(
      itemCount: _staffList.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final staff = _staffList[index];

        return ListTile(
          onTap: () => _showStaffActions(staff, index),
          leading: CircleAvatar(
            child: Text(
              staff.fullName.isNotEmpty ? staff.fullName[0].toUpperCase() : '?',
            ),
          ),
          title: Text(staff.fullName),
          subtitle: Text(
            'Staff ID: ${staff.staffId}\n'
            'Department: ${staff.department}\n'
            'Shift: ${staff.shiftName ?? "Not Assigned"}\n'
            'Face: ${staff.faceImagePath == null || staff.faceImagePath!.isEmpty ? "Not Registered" : "Registered"}',
          ),
          isThreeLine: false,
          trailing: Icon(
            staff.isActive ? Icons.check_circle : Icons.cancel,
            color: staff.isActive ? Colors.green : Colors.red,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {

    if (_loadingRole) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Management'),
      ),
      body: _staffList.isEmpty ? _buildEmptyState() : _buildStaffList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddStaffDialog,
        child: const Icon(Icons.add),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final role = await SessionManager.getRole();

    if (!mounted) return;

    setState(() {
      _role = role;
      _loadingRole = false;
    });
  }
}

class AddStaffDialog extends StatefulWidget {
  final StaffModel? existingStaff;

  const AddStaffDialog({super.key, this.existingStaff});

  @override
  State<AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<AddStaffDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _staffIdController;
  late final TextEditingController _fullNameController;
  late final TextEditingController _departmentController;
  late final TextEditingController _mobileController;

  @override
  void initState() {
    super.initState();

    _staffIdController = TextEditingController(
      text: widget.existingStaff?.staffId ?? '',
    );
    _fullNameController = TextEditingController(
      text: widget.existingStaff?.fullName ?? '',
    );
    _departmentController = TextEditingController(
      text: widget.existingStaff?.department ?? '',
    );
    _mobileController = TextEditingController(
      text: widget.existingStaff?.mobile ?? '',
    );
  }

  @override
  void dispose() {
    _staffIdController.dispose();
    _fullNameController.dispose();
    _departmentController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  void _saveStaff() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final staff = StaffModel(
      id: widget.existingStaff?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      staffId: _staffIdController.text.trim(),
      fullName: _fullNameController.text.trim(),
      department: _departmentController.text.trim(),
      mobile: _mobileController.text.trim(),
      isActive: widget.existingStaff?.isActive ?? true,
      faceImagePath: widget.existingStaff?.faceImagePath,
      faceEmbedding: widget.existingStaff?.faceEmbedding,
      shiftId: widget.existingStaff?.shiftId,
      shiftName: widget.existingStaff?.shiftName,
    );

    Navigator.pop(context, staff);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingStaff != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Staff' : 'Add Staff'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _staffIdController,
                  decoration: const InputDecoration(
                    labelText: 'Staff ID',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter staff ID';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _fullNameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter full name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _departmentController,
                  decoration: const InputDecoration(
                    labelText: 'Department',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter department';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _mobileController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Mobile Number',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _saveStaff,
          child: Text(isEdit ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}

class AssignShiftDialog extends StatefulWidget {
  final String? currentShiftId;

  const AssignShiftDialog({
    super.key,
    this.currentShiftId,
  });

  @override
  State<AssignShiftDialog> createState() => _AssignShiftDialogState();
}

class _AssignShiftDialogState extends State<AssignShiftDialog> {
  ShiftModel? _selectedShift;

  @override
  void initState() {
    super.initState();

    if (widget.currentShiftId != null) {
      for (final shift in ShiftStore.shiftList) {
        if (shift.id == widget.currentShiftId) {
          _selectedShift = shift;
          break;
        }
      }
    }
  }

  void _save() {
    if (_selectedShift == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a shift')),
      );
      return;
    }

    Navigator.pop(context, _selectedShift);
  }

  @override
  Widget build(BuildContext context) {
    final activeShifts =
        ShiftStore.shiftList.where((shift) => shift.isActive).toList();

    return AlertDialog(
      title: const Text('Assign Shift'),
      content: SizedBox(
        width: 400,
        child: DropdownButtonFormField<ShiftModel>(
          initialValue: _selectedShift,
          decoration: const InputDecoration(
            labelText: 'Select Shift',
            border: OutlineInputBorder(),
          ),
          items: activeShifts.map((shift) {
            return DropdownMenuItem(
              value: shift,
              child: Text(
                '${shift.name} (${shift.startTime} - ${shift.endTime})',
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedShift = value;
            });
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Assign'),
        ),
      ],
    );
  }
}