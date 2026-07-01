import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'cart_provider.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AppState>().loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<AppState>().orders;
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: Colors.red,
        title: const Text('My Orders', style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: orders.isEmpty
          ? const Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey),
                SizedBox(height: 12),
                Text('No orders yet', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ]))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 4)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius:
                                const BorderRadius.vertical(top: Radius.circular(12))),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(order.orderId,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold, fontSize: 13)),
                              const SizedBox(height: 2),
                              Text(order.placedAt,
                                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            ]),
                            _statusBadge(order.status),
                          ],
                        ),
                      ),
                      ...order.items.map((item) => Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Row(children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset(item.product.image,
                                    width: 60, height: 60, fit: BoxFit.cover),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(item.product.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w500)),
                                  Text('Qty: ${item.quantity}',
                                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                                ]),
                              ),
                              Text('\$${(item.product.price * item.quantity).toStringAsFixed(2)}',
                                  style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ]),
                          )),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _orderTracker(order.status),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  const Text('Deliver to',
                                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                                  Text(order.address,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12)),
                                ]),
                              ),
                              Text('Total: \$${order.total.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold, color: Colors.red)),
                            ],
                          ),
                        ]),
                      ),
                    ],
                  ),
                );
              }),
    );
  }

  Widget _statusBadge(String status) {
    final color = status == 'Delivered' ? Colors.green : Colors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(status,
          style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }

  Widget _orderTracker(String status) {
    final steps = ['Order Placed', 'Processing', 'Shipped', 'Out for Delivery', 'Delivered'];
    final currentStep = steps.indexOf(status);
    return Row(
      children: List.generate(steps.length, (i) {
        final done = i <= currentStep;
        return Expanded(
          child: Row(children: [
            Column(children: [
              Container(
                width: 18, height: 18,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? Colors.red : Colors.grey.shade300),
                child: done ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
              ),
              const SizedBox(height: 4),
              Text(steps[i].split(' ').first,
                  style: TextStyle(fontSize: 8, color: done ? Colors.red : Colors.grey)),
            ]),
            if (i < steps.length - 1)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 16),
                  color: i < currentStep ? Colors.red : Colors.grey.shade300,
                ),
              ),
          ]),
        );
      }),
    );
  }
}
