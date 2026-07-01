import 'package:flutter/material.dart';
import 'models/product.dart';
import 'api_service.dart';

class CartItem {
  final Product product;
  int quantity;
  CartItem({required this.product, this.quantity = 1});
}

class OrderItem {
  final String id;
  final String orderId;
  final List<CartItem> items;
  final double total;
  final String address;
  final String paymentMethod;
  final String placedAt;
  String status;

  OrderItem({
    required this.id,
    required this.orderId,
    required this.items,
    required this.total,
    required this.address,
    required this.paymentMethod,
    required this.placedAt,
    this.status = 'Order Placed',
  });
}

class AppState extends ChangeNotifier {
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal();

  List<CartItem> _cart = [];
  List<Product> _favorites = [];
  List<OrderItem> _orders = [];
  Map<String, dynamic>? _user;
  bool _loading = false;

  List<CartItem> get cart => _cart;
  List<Product> get favorites => _favorites;
  List<OrderItem> get orders => _orders;
  Map<String, dynamic>? get user => _user;
  bool get loading => _loading;
  bool get isLoggedIn => _user != null;

  int get cartCount => _cart.fold(0, (sum, item) => sum + item.quantity);
  double get cartTotal =>
      _cart.fold(0.0, (sum, item) => sum + item.product.price * item.quantity);

  void _setLoading(bool v) {
    _loading = v;
    notifyListeners();
  }

  // ── AUTH ─────────────────────────────────────────────────────────────────
  Future<String?> login(String email, String password) async {
    _setLoading(true);
    try {
      final data = await ApiService.login(email, password);
      if (data['error'] != null) return data['error'];
      _user = data['user'];
      await loadAll();
      return null;
    } catch (e) {
      return 'Connection error. Is the server running?';
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> register(String name, String email, String password, String phone) async {
    _setLoading(true);
    try {
      final data = await ApiService.register(name, email, password, phone);
      if (data['error'] != null) return data['error'];
      _user = data['user'];
      await loadAll();
      return null;
    } catch (e) {
      return 'Connection error. Is the server running?';
    } finally {
      _setLoading(false);
    }
  }

  Future<void> tryAutoLogin() async {
    final user = await ApiService.getSavedUser();
    if (user != null) {
      _user = user;
      await loadAll();
    }
  }

  Future<void> logout() async {
    await ApiService.logout();
    _user = null;
    _cart = [];
    _favorites = [];
    _orders = [];
    notifyListeners();
  }

  // ── LOAD ALL ─────────────────────────────────────────────────────────────
  Future<void> loadAll() async {
    await Future.wait([loadCart(), loadFavorites(), loadOrders()]);
  }

  // ── CART ─────────────────────────────────────────────────────────────────
  Future<void> loadCart() async {
    try {
      final data = await ApiService.getCart();
      _cart = data.map((item) {
        final product = Product(
          id: (item['product_id'] ?? '').toString(),
          name: item['name'],
          category: item['category'],
          image: item['image'],
          description: item['description'],
          price: (item['price'] as num).toDouble(),
          quatity: 1,
        );
        return CartItem(product: product, quantity: item['quantity']);
      }).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> addToCart(Product product, int quantity) async {
    final index = _cart.indexWhere((c) => c.product.id == product.id);
    if (index >= 0) {
      _cart[index].quantity += quantity;
    } else {
      _cart.add(CartItem(product: product, quantity: quantity));
    }
    notifyListeners();
    await ApiService.addToCart(product.id, quantity);
  }

  Future<void> removeFromCart(String productId) async {
    _cart.removeWhere((c) => c.product.id == productId);
    notifyListeners();
    await ApiService.removeFromCart(productId);
  }

  Future<void> updateCartQty(String productId, int quantity) async {
    final index = _cart.indexWhere((c) => c.product.id == productId);
    if (index >= 0) {
      if (quantity <= 0) {
        _cart.removeAt(index);
      } else {
        _cart[index].quantity = quantity;
      }
    }
    notifyListeners();
    await ApiService.updateCartQty(productId, quantity);
  }

  // ── FAVORITES ────────────────────────────────────────────────────────────
  Future<void> loadFavorites() async {
    try {
      _favorites = await ApiService.getFavorites();
      notifyListeners();
    } catch (_) {}
  }

  bool isFavorite(String productId) => _favorites.any((p) => p.id == productId);

  Future<void> toggleFavorite(Product product) async {
    if (isFavorite(product.id)) {
      _favorites.removeWhere((p) => p.id == product.id);
      notifyListeners();
      await ApiService.removeFavorite(product.id);
    } else {
      _favorites.add(product);
      notifyListeners();
      await ApiService.addFavorite(product.id);
    }
  }

  // ── ORDERS ───────────────────────────────────────────────────────────────
  Future<void> loadOrders() async {
    try {
      final data = await ApiService.getOrders();
      _orders = data.map((o) {
        final items = (o['items'] as List).map((item) {
          final product = Product(
            id: (item['product_id'] ?? '').toString(),
            name: item['name'],
            category: item['category'],
            image: item['image'],
            description: item['description'],
            price: (item['price'] as num).toDouble(),
            quatity: 1,
          );
          return CartItem(product: product, quantity: item['quantity']);
        }).toList();
        final rawId = (o['id'] ?? o['_id'] ?? '').toString();
        return OrderItem(
          id: rawId,
          orderId: 'ORD-$rawId',
          items: items,
          total: (o['total'] as num).toDouble(),
          address: o['address'],
          paymentMethod: o['payment_method'],
          placedAt: o['placed_at']?.toString() ?? '',
          status: o['status'] ?? 'Order Placed',
        );
      }).toList();
      notifyListeners();
    } catch (_) {}
  }

  Future<OrderItem?> placeOrder({
    required String address,
    required String paymentMethod,
  }) async {
    try {
      final items = _cart.map((c) => {
            'product_id': c.product.id,
            'quantity': c.quantity,
            'price': c.product.price,
          }).toList();
      await ApiService.placeOrder(
        address: address,
        paymentMethod: paymentMethod,
        items: items,
        total: cartTotal,
      );
      _cart = [];
      await loadOrders();
      return _orders.isNotEmpty ? _orders.first : null;
    } catch (_) {
      return null;
    }
  }
}
