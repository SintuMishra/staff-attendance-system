import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'shift_model.dart';

class ShiftStore {
  static const String _shiftKey = 'shift_list';

  static final List<ShiftModel> shiftList = [];

  static ShiftModel? getShiftById(String? shiftId) {
    if (shiftId == null) return null;

    for (final shift in shiftList) {
      if (shift.id == shiftId) {
        return shift;
      }
    }

    return null;
  }

  static Future<void> loadShifts() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_shiftKey);

    if (data == null) return;

    final decoded = jsonDecode(data);

    shiftList.clear();

    for (final item in decoded) {
      shiftList.add(ShiftModel.fromMap(item));
    }
  }

  static Future<void> saveShifts() async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      shiftList.map((e) => e.toMap()).toList(),
    );

    await prefs.setString(_shiftKey, encoded);
  }
}