import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  static const String baseUrl = 'http://127.0.0.1:8000/api/accounts';

  static Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String firstName,
    required String lastName,
    required String phoneNumber,
    required String password,
    required String role,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'email': email,
        'first_name': firstName,
        'last_name': lastName,
        'phone_number': phoneNumber,
        'password': password,
        'role': role,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      await _saveSession(data);
      return Map<String, dynamic>.from(data['user']);
    }

    throw Exception(_errorMessage(data));
  }

  static Future<Map<String, dynamic>> login({
    required String username,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login/'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'username': username, 'password': password}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode != 200) {
      throw Exception(_errorMessage(data));
    }

    await _saveTokens(data);

    // Get logged-in user's profile and role
    final user = await getCurrentUser();

    return user;
  }

  static Future<void> _saveSession(Map<String, dynamic> data) async {
    await _saveTokens(data);
  }

  static Future<void> _saveTokens(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('access_token', data['access']);
    await prefs.setString('refresh_token', data['refresh']);
  }

  static Future<Map<String, dynamic>> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');

    if (token == null) {
      throw Exception('Please login first.');
    }

    final response = await http.get(
      Uri.parse('$baseUrl/me/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception('Unable to load user profile: ${response.body}');
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final refresh = prefs.getString('refresh_token');
    final access = prefs.getString('access_token');

    if (refresh != null && access != null) {
      try {
        await http.post(
          Uri.parse('$baseUrl/logout/'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $access',
          },
          body: jsonEncode({'refresh': refresh}),
        );
      } catch (_) {
        // Clear local session even if server request fails.
      }
    }

    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
  }

  static String _errorMessage(dynamic data) {
    if (data is Map) {
      if (data['detail'] != null) {
        return data['detail'].toString();
      }

      return data.entries
          .map((entry) => '${entry.key}: ${entry.value}')
          .join('\n');
    }

    return 'Request failed. Please try again.';
  }
}
