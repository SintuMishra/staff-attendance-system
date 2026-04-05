import 'package:flutter/material.dart';
import 'shift_model.dart';
import 'shift_store.dart';
import '../../core/session_manager.dart';

class ShiftManagementScreen extends StatefulWidget {
  const ShiftManagementScreen({super.key});

  @override
  State<ShiftManagementScreen> createState() => _ShiftManagementScreenState();
}

class _ShiftManagementScreenState extends State<ShiftManagementScreen> {
  final List<ShiftModel> _shiftList = ShiftStore.shiftList;

  void _openAddShiftDialog() async {
    final newShift = await showDialog<ShiftModel>(
      context: context,
      builder: (context) => const AddShiftDialog(),
    );

    if (newShift != null) {
      setState(() {
        _shiftList.add(newShift);
      });

      await ShiftStore.saveShifts();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${newShift.name} added successfully')),
      );
    }
  }

  void _openEditShiftDialog(ShiftModel shift, int index) async {
    final updatedShift = await showDialog<ShiftModel>(
      context: context,
      builder: (context) => AddShiftDialog(existingShift: shift),
    );

    if (updatedShift != null) {
      setState(() {
        _shiftList[index] = updatedShift;
      });

      await ShiftStore.saveShifts();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${updatedShift.name} updated successfully')),
      );
    }
  }

  void _toggleShiftStatus(int index) async {
    final shift = _shiftList[index];

    final updatedShift = shift.copyWith(
      isActive: !shift.isActive,
    );

    setState(() {
      _shiftList[index] = updatedShift;
    });

    await ShiftStore.saveShifts();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          updatedShift.isActive
              ? '${updatedShift.name} activated'
              : '${updatedShift.name} deactivated',
        ),
      ),
    );
  }

  void _showShiftActions(ShiftModel shift, int index) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit Shift'),
                onTap: () {
                  Navigator.pop(context);
                  _openEditShiftDialog(shift, index);
                },
              ),
              ListTile(
                leading: Icon(
                  shift.isActive ? Icons.block : Icons.check_circle,
                ),
                title: Text(
                  shift.isActive ? 'Deactivate Shift' : 'Activate Shift',
                ),
                onTap: () {
                  Navigator.pop(context);
                  _toggleShiftStatus(index);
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
        'No shifts added yet.\nClick + to add shift.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }

  Widget _buildShiftList() {
    return ListView.separated(
      itemCount: _shiftList.length,
      separatorBuilder: (context, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final shift = _shiftList[index];
        return ListTile(
          onTap: () => _showShiftActions(shift, index),
          leading: CircleAvatar(
            child: Text(
              shift.name.isNotEmpty ? shift.name[0].toUpperCase() : '?',
            ),
          ),
          title: Text(shift.name),
          subtitle: Text(
            'Start: ${shift.startTime}\n'
            'End: ${shift.endTime}\n'
            'Overnight: ${shift.isOvernight ? "Yes" : "No"}',
          ),
          isThreeLine: true,
          trailing: Icon(
            shift.isActive ? Icons.check_circle : Icons.cancel,
            color: shift.isActive ? Colors.green : Colors.red,
          ),
        );
      },
    );
  }

  String? _role;
  bool _loadingRole = true;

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

  @override
  Widget build(BuildContext context) {

    if (_loadingRole) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_role != 'admin') {
      return Scaffold(
        appBar: AppBar(title: const Text('Shift Management')),
        body: const Center(
          child: Text(
            'Access denied.\nOnly admin can manage shifts.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shift Management'),
      ),
      body: _shiftList.isEmpty
          ? _buildEmptyState()
          : _buildShiftList(),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddShiftDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}

class AddShiftDialog extends StatefulWidget {
  final ShiftModel? existingShift;

  const AddShiftDialog({super.key, this.existingShift});

  @override
  State<AddShiftDialog> createState() => _AddShiftDialogState();
}

class _AddShiftDialogState extends State<AddShiftDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _startTimeController;
  late final TextEditingController _endTimeController;

  bool _isOvernight = false;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.existingShift?.name ?? '',
    );
    _startTimeController = TextEditingController(
      text: widget.existingShift?.startTime ?? '',
    );
    _endTimeController = TextEditingController(
      text: widget.existingShift?.endTime ?? '',
    );
    _isOvernight = widget.existingShift?.isOvernight ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _startTimeController.dispose();
    _endTimeController.dispose();
    super.dispose();
  }

  void _saveShift() {
    if (!_formKey.currentState!.validate()) return;

    final shift = ShiftModel(
      id: widget.existingShift?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      startTime: _startTimeController.text.trim(),
      endTime: _endTimeController.text.trim(),
      isOvernight: _isOvernight,
      isActive: widget.existingShift?.isActive ?? true,
    );

    Navigator.pop(context, shift);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingShift != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Shift' : 'Add Shift'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Shift Name',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter shift name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _startTimeController,
                  decoration: const InputDecoration(
                    labelText: 'Start Time (HH:mm)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter start time';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _endTimeController,
                  decoration: const InputDecoration(
                    labelText: 'End Time (HH:mm)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter end time';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  value: _isOvernight,
                  title: const Text('Overnight Shift'),
                  onChanged: (value) {
                    setState(() {
                      _isOvernight = value;
                    });
                  },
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
          onPressed: _saveShift,
          child: Text(isEdit ? 'Update' : 'Save'),
        ),
      ],
    );
  }
}