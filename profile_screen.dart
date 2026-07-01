import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'cart_provider.dart';
import 'orders_screen.dart';
import 'cart_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final user = appState.user;

    return Container(
      color: Colors.grey.shade100,
      child: SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            color: Colors.red,
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Column(children: [
              const CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, size: 50, color: Colors.red),
              ),
              const SizedBox(height: 10),
              Text(user?['name'] ?? 'Guest',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              Text(user?['email'] ?? '',
                  style: const TextStyle(color: Colors.white70)),
            ]),
          ),
          const SizedBox(height: 12),
          _card([
            _tile(context, Icons.receipt_long, 'My Orders',
                subtitle: '${appState.orders.length} order(s)',
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const OrdersScreen()))),
            _tile(context, Icons.shopping_cart, 'My Cart',
                subtitle: '${appState.cartCount} item(s)',
                onTap: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const CartScreen()))),
            _tile(context, Icons.favorite, 'Wishlist',
                subtitle: '${appState.favorites.length} item(s)'),
          ]),
          const SizedBox(height: 12),
          _card([
            _tile(context, Icons.location_on, 'Delivery Addresses'),
            _tile(context, Icons.payment, 'Payment Methods'),
            _tile(context, Icons.notifications, 'Notifications'),
          ]),
          const SizedBox(height: 12),
          _card([
            _tile(context, Icons.help_outline, 'Help & Support'),
            _tile(context, Icons.privacy_tip_outlined, 'Privacy Policy'),
            _tile(context, Icons.logout, 'Logout', color: Colors.red,
                onTap: () => context.read<AppState>().logout()),
          ]),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  Widget _card(List<Widget> tiles) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)],
      ),
      child: Column(children: tiles),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title,
      {String? subtitle, VoidCallback? onTap, Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.red),
      title: Text(title, style: TextStyle(color: color)),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap,
    );
  }
}
