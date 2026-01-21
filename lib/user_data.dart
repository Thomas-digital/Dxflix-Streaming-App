import 'package:shared_preferences/shared_preferences.dart';

class UserData {
  // Save User Info (Call this after Login or Signup)
  static Future<void> saveUser(String name, String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('username', name);
    await prefs.setString('email', email);
    await prefs.setBool('isLoggedIn', true);
  }

  // Get User Info (Call this on Profile Page)
  static Future<Map<String, String>> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    String name = prefs.getString('username') ?? "Guest User";
    String email = prefs.getString('email') ?? "Sign in to see profile";
    return {"name": name, "email": email};
  }

  // Logout (Clear data)
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Wipes the memory
  }
}