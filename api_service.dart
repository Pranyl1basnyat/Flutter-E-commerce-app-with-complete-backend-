import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'models/product.dart';

class ApiService {
  static String get baseUrl {
    // Use 10.0.2.2 for Android emulator, actual IP for physical device/web
    return 'http://192.168.1.9:3000';
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── AUTH ────────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> register(
      String name, String email, String password, String phone) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name, 'email': email, 'password': password, 'phone': phone}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode == 200) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      await prefs.setString('user', jsonEncode(data['user']));
    }
    return data;
  }

  static Future<Map<String, dynamic>> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    final data = jsonDecode(res.body);
    if (res.statusCode == 200) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      await prefs.setString('user', jsonEncode(data['user']));
    }
    return data;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  static Future<Map<String, dynamic>?> getSavedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final user = prefs.getString('user');
    return user != null ? jsonDecode(user) : null;
  }

  static Future<Map<String, dynamic>> getProfile() async {
    final res = await http.get(Uri.parse('$baseUrl/auth/profile'), headers: await _headers());
    return jsonDecode(res.body);
  }

  static Future<void> updateProfile(String name, String phone, String address) async {
    await http.put(
      Uri.parse('$baseUrl/auth/profile'),
      headers: await _headers(),
      body: jsonEncode({'name': name, 'phone': phone, 'address': address}),
    );
  }

  // ── PRODUCTS ────────────────────────────────────────────────────────────────
  static Future<List<Product>> getProducts({String category = 'All'}) async {
    final uri = Uri.parse('$baseUrl/products${category != 'All' ? '?category=$category' : ''}');
    final res = await http.get(uri, headers: await _headers());
    final List data = jsonDecode(res.body);
    return data.map((p) => Product.fromJson(p)).toList();
  }

  // ── CART ────────────────────────────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getCart() async {
    final res = await http.get(Uri.parse('$baseUrl/cart'), headers: await _headers());
    final List data = jsonDecode(res.body);
    return data.cast<Map<String, dynamic>>();
  }

  static Future<void> addToCart(String productId, int quantity) async {
    await http.post(
      Uri.parse('$baseUrl/cart'),
      headers: await _headers(),
      body: jsonEncode({'product_id': productId, 'quantity': quantity}),
    );
  }

  static Future<void> updateCartQty(String productId, int quantity) async {
    await http.put(
      Uri.parse('$baseUrl/cart/$productId'),
      headers: await _headers(),
      body: jsonEncode({'quantity': quantity}),
    );
  }

  static Future<void> removeFromCart(String productId) async {
    await http.delete(Uri.parse('$baseUrl/cart/$productId'), headers: await _headers());
  }

  // ── ORDERS ──────────────────────────────────────────────────────────────────
  static Future<List<Map<String, dynamic>>> getOrders() async {
    final res = await http.get(Uri.parse('$baseUrl/orders'), headers: await _headers());
    final List data = jsonDecode(res.body);
    return data.cast<Map<String, dynamic>>();
  }

  static Future<Map<String, dynamic>> placeOrder({
    required String address,
    required String paymentMethod,
    required List<Map<String, dynamic>> items,
    required double total,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: await _headers(),
      body: jsonEncode({
        'address': address,
        'payment_method': paymentMethod,
        'items': items,
        'total': total,
      }),
    );
    return jsonDecode(res.body);
  }

  // ── FAVORITES ───────────────────────────────────────────────────────────────
  static Future<List<Product>> getFavorites() async {
    final res = await http.get(Uri.parse('$baseUrl/favorites'), headers: await _headers());
    final List data = jsonDecode(res.body);
    return data.map((p) => Product.fromJson(p)).toList();
  }

  static Future<void> addFavorite(String productId) async {
    await http.post(Uri.parse('$baseUrl/favorites/$productId'), headers: await _headers());
  }

  static Future<void> removeFavorite(String productId) async {
    await http.delete(Uri.parse('$baseUrl/favorites/$productId'), headers: await _headers());
  }
}
