import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'cart_provider.dart';
import 'order_confirmation_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _zipCtrl = TextEditingController();
  String _paymentMethod = 'Credit Card';
  final List<String> _paymentMethods = ['Credit Card', 'Debit Card', 'Cash on Delivery', 'PayPal'];
  bool _placing = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    if (user != null) {
      _nameCtrl.text = user['name'] ?? '';
      _phoneCtrl.text = user['phone'] ?? '';
      _addressCtrl.text = user['address'] ?? '';
    }
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _placing = true);
    final address = '${_nameCtrl.text}, ${_addressCtrl.text}, ${_cityCtrl.text} ${_zipCtrl.text}';
    final order = await context.read<AppState>().placeOrder(
          address: address,
          paymentMethod: _paymentMethod,
        );
    setState(() => _placing = false);
    if (!mounted) return;
    if (order != null) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => OrderConfirmationScreen(order: order)),
        (route) => route.isFirst,
      );
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Failed to place order. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.red,
        title: const Text('Checkout', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _title('Delivery Address'),
              const SizedBox(height: 10),
              _field(_nameCtrl, 'Full Name', Icons.person),
              _field(_phoneCtrl, 'Phone Number', Icons.phone, type: TextInputType.phone),
              _field(_addressCtrl, 'Street Address', Icons.home),
              Row(children: [
                Expanded(child: _field(_cityCtrl, 'City', Icons.location_city)),
                const SizedBox(width: 10),
                Expanded(child: _field(_zipCtrl, 'ZIP Code', Icons.pin, type: TextInputType.number)),
              ]),
              const SizedBox(height: 20),
              _title('Payment Method'),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)]),
                child: Column(
                  children: _paymentMethods.map((m) => InkWell(
                        onTap: () => setState(() => _paymentMethod = m),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          child: Row(children: [
                            Icon(_payIcon(m), color: Colors.red),
                            const SizedBox(width: 12),
                            Expanded(child: Text(m)),
                            Container(
                              width: 20, height: 20,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.red, width: 2),
                                color: _paymentMethod == m ? Colors.red : Colors.white,
                              ),
                              child: _paymentMethod == m
                                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                                  : null,
                            ),
                          ]),
                        ),
                      )).toList(),
                ),
              ),
              const SizedBox(height: 20),
              _title('Order Summary'),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)]),
                child: Column(children: [
                  ...appState.cart.map((item) => ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.asset(item.product.image, width: 50, height: 50, fit: BoxFit.cover),
                        ),
                        title: Text(item.product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text('Qty: ${item.quantity}'),
                        trailing: Text('\$${(item.product.price * item.quantity).toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      )),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        Text('\$${appState.cartTotal.toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.red)),
                      ],
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                  onPressed: _placing ? null : _placeOrder,
                  child: _placing
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Place Order', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon,
      {TextInputType type = TextInputType.text}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: ctrl, keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: Colors.red),
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        ),
        validator: (v) => v == null || v.isEmpty ? 'Required' : null,
      ),
    );
  }

  Widget _title(String t) =>
      Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold));

  IconData _payIcon(String m) {
    switch (m) {
      case 'Credit Card': return Icons.credit_card;
      case 'Debit Card': return Icons.payment;
      case 'Cash on Delivery': return Icons.money;
      default: return Icons.account_balance_wallet;
    }
  }
}
