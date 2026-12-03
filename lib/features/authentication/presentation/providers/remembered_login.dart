import 'package:shared_preferences/shared_preferences.dart';

/// "Remember me" (KT 6): keeps only the sign-in id (email or mobile) on the
/// device - never the password. Failures are ignored; it is a convenience.
abstract final class RememberedLogin {
  static const _key = 'fimer.remembered_login';

  static Future<String?> read() async {
    try {
      return (await SharedPreferences.getInstance()).getString(_key);
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(String? loginId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      loginId == null ? await prefs.remove(_key) : await prefs.setString(_key, loginId);
    } catch (_) {
      // Not available on this platform: sign-in still works.
    }
  }
}
