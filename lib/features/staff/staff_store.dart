import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'staff_model.dart';

class StaffStore {
  static const String _staffKey = 'staff_list';
  static final List<StaffModel> staffList = [];

  static Future<void> loadStaff() async {
    final prefs = await SharedPreferences.getInstance();
    final staffJson = prefs.getString(_staffKey);

    if (staffJson == null || staffJson.isEmpty) {
      staffList.clear();
      return;
    }

    final List<dynamic> decoded = jsonDecode(staffJson);
    staffList
      ..clear()
      ..addAll(
        decoded.map((item) => StaffModel.fromMap(item)).toList(),
      );
  }

  static Future<void> saveStaff() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      staffList.map((staff) => staff.toMap()).toList(),
    );
    await prefs.setString(_staffKey, encoded);
  }
}