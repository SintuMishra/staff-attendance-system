import 'database_helper.dart';
import 'user_model.dart';

class AuthService {
  static Future<UserModel?> login(String username, String password) async {
    final db = await DatabaseHelper.database;

    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, password],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return UserModel.fromMap(result.first);
  }

  static Future<bool> changePassword({
    required String username,
    required String currentPassword,
    required String newPassword,
  }) async {
    final db = await DatabaseHelper.database;

    final result = await db.query(
      'users',
      where: 'username = ? AND password = ?',
      whereArgs: [username, currentPassword],
      limit: 1,
    );

    if (result.isEmpty) {
      return false;
    }

    await db.update(
      'users',
      {'password': newPassword},
      where: 'username = ?',
      whereArgs: [username],
    );

    return true;
  }
}