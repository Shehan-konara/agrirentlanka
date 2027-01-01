import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  // Get JWT access token
  static Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('access_token');
  }

  // Common headers
  static Future<Map<String, String>> _headers({
    bool authenticated = false,
  }) async {
    final headers = {'Content-Type': 'application/json'};

    if (authenticated) {
      final token = await _getToken();

      if (token == null) {
        throw Exception('Please login first.');
      }

      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  // GET all equipment - Public
  static Future<dynamic> getEquipment() async {
    final response = await http.get(
      Uri.parse('$baseUrl/equipment/'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load equipment: ${response.body}');
  }

  // GET logged-in owner's equipment
  static Future<dynamic> getMyEquipment() async {
    final response = await http.get(
      Uri.parse('$baseUrl/equipment/?mine=true'),
      headers: await _headers(authenticated: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load my equipment: ${response.body}');
  }

  // GET owner's bookings
  static Future<dynamic> getOwnerBookings() async {
    final response = await http.get(
      Uri.parse('$baseUrl/bookings/'),
      headers: await _headers(authenticated: true),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load bookings: ${response.body}');
  }

  // APPROVE booking
  static Future<void> approveBooking(int id) async {
    final response = await http.post(
      Uri.parse('$baseUrl/bookings/$id/approve/'),
      headers: await _headers(authenticated: true),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to approve booking: ${response.body}');
    }
  }

  // REJECT booking
  static Future<void> rejectBooking(int id) async {
    final response = await http.post(
      Uri.parse('$baseUrl/bookings/$id/reject/'),
      headers: await _headers(authenticated: true),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to reject booking: ${response.body}');
    }
  }

  // GET categories
  static Future<List<dynamic>> getCategories() async {
    final response = await http.get(
      Uri.parse('$baseUrl/categories/'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data is List) return data;
      if (data is Map) return data['results'] ?? [];
    }

    throw Exception('Failed to load categories: ${response.body}');
  }

  // GET agricultural sectors
  static Future<List<dynamic>> getSectors() async {
    final response = await http.get(
      Uri.parse('$baseUrl/sectors/'),
      headers: await _headers(),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data is List) return data;
      if (data is Map) return data['results'] ?? [];
    }

    throw Exception('Failed to load sectors: ${response.body}');
  }

  // ADD equipment
  static Future<dynamic> addEquipment({
    required String name,
    required int sector,
    required int category,
    required String description,
    required double rentalPrice,
    required String location,
    bool isAvailable = true,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/equipment/'),
      headers: await _headers(authenticated: true),
      body: jsonEncode({
        'name': name,
        'sector': sector,
        'category': category,
        'description': description,
        'rental_price': rentalPrice.toStringAsFixed(2),
        'location': location,
        'is_available': isAvailable,
      }),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to add equipment: ${response.body}');
  }

  // UPDATE equipment
  static Future<dynamic> updateEquipment({
    required int id,
    required String name,
    required int sector,
    required int category,
    required String description,
    required double rentalPrice,
    required String location,
    required bool isAvailable,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/equipment/$id/'),
      headers: await _headers(authenticated: true),
      body: jsonEncode({
        'name': name,
        'sector': sector,
        'category': category,
        'description': description,
        'rental_price': rentalPrice.toStringAsFixed(2),
        'location': location,
        'is_available': isAvailable,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to update equipment: ${response.body}');
  }

  // DELETE equipment
  static Future<void> deleteEquipment(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/equipment/$id/'),
      headers: await _headers(authenticated: true),
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to delete equipment: ${response.body}');
    }
  }
}
