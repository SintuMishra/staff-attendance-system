import 'package:flutter/material.dart';

import 'core/session_manager.dart';
import 'features/auth/login/login_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/staff/staff_store.dart';
import 'features/attendance/attendance_store.dart';
import 'features/shifts/shift_store.dart';
import 'core/database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.database;
  await StaffStore.loadStaff();
  await AttendanceStore.loadAttendance();
  await ShiftStore.loadShifts();

  final loggedIn = await SessionManager.isLoggedIn();

  runApp(MyApp(loggedIn: loggedIn));
}

class MyApp extends StatelessWidget {
  final bool loggedIn;

  const MyApp({super.key, required this.loggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Staff Attendance System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: loggedIn ? const DashboardScreen() : const LoginScreen(),
    );
  }
}