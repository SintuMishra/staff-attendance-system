import 'package:flutter/material.dart';

import '../../core/session_manager.dart';
import '../attendance/camera_attendance_screen.dart';
import '../attendance/manual_attendance_screen.dart';
import '../attendance/face_camera_screen.dart';
import '../auth/change_password_screen.dart';
import '../auth/login/login_screen.dart';
import '../reports/reports_home_screen.dart';
import '../shifts/shift_management_screen.dart';
import '../staff/staff_management_screen.dart';
import '../staff/staff_store.dart';
import '../../core/backup_restore_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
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

  bool get _isAdmin => _role == 'admin';
  bool get _isOperator => _role == 'operator';

  Widget _buildMenuCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 3,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                child: Icon(icon, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMenuItems(BuildContext context) {
    final items = <Widget>[
      _buildMenuCard(
        context: context,
        icon: Icons.camera_alt,
        title: 'Face Attendance',
        subtitle: 'Mark attendance using face recognition',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const FaceCameraScreen(),
            ),
          );
        },
      ),
      _buildMenuCard(
        context: context,
        icon: Icons.assessment,
        title: 'Reports',
        subtitle: 'View daily and monthly attendance reports',
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ReportsHomeScreen(),
            ),
          );
        },
      ),
    ];

    if (_isAdmin) {
      items.addAll([
        _buildMenuCard(
          context: context,
          icon: Icons.people,
          title: 'Staff Management',
          subtitle: 'Add, edit, assign shifts, or delete staff',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const StaffManagementScreen(),
              ),
            );
          },
        ),
        _buildMenuCard(
          context: context,
          icon: Icons.schedule,
          title: 'Shift Management',
          subtitle: 'Add, edit, and manage shift timings',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ShiftManagementScreen(),
              ),
            );
          },
        ),
        _buildMenuCard(
          context: context,
          icon: Icons.edit_note,
          title: 'Manual Attendance',
          subtitle: 'Enter attendance manually using staff ID',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ManualAttendanceScreen(
                  staffList: StaffStore.staffList,
                ),
              ),
            );
          },
        ),
        _buildMenuCard(
          context: context,
          icon: Icons.logout,
          title: 'Manual Exit Attendance',
          subtitle: 'Capture staff exit attendance manually by camera',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CameraAttendanceScreen(
                  staffList: StaffStore.staffList,
                  attendanceType: 'Exit',
                ),
              ),
            );
          },
        ),
        _buildMenuCard(
          context: context,
          icon: Icons.backup,
          title: 'Backup Data',
          subtitle: 'Export all staff, shifts, and attendance data',
          onTap: () async {
            await BackupRestoreService.createBackup();

            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Backup created successfully')),
            );
          },
        ),
        _buildMenuCard(
          context: context,
          icon: Icons.restore,
          title: 'Restore Data',
          subtitle: 'Restore app data from backup file',
          onTap: () async {
            final restored = await BackupRestoreService.restoreBackup();

            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  restored ? 'Backup restored successfully' : 'Restore cancelled',
                ),
              ),
            );
          },
        ),
        _buildMenuCard(
          context: context,
          icon: Icons.lock_reset,
          title: 'Change Password',
          subtitle: 'Update your login password',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ChangePasswordScreen(),
              ),
            );
          },
        ),
      ]);
    }

    if (_isOperator) {
      items.add(
        _buildMenuCard(
          context: context,
          icon: Icons.lock_reset,
          title: 'Change Password',
          subtitle: 'Update your login password',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ChangePasswordScreen(),
              ),
            );
          },
        ),
      );
    }

    return items;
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
        title: Text(
          _isAdmin ? 'Dashboard (Admin)' : 'Dashboard (Operator)',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await SessionManager.logout();

              if (!context.mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (context) => const LoginScreen(),
                ),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: _buildMenuItems(context),
        ),
      ),
    );
  }
}