import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/admin/widgets/order_status_chip.dart';
import 'package:roomloom/providers/profile_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/order.dart';
import '../../services/order_service.dart';
import 'seller_order_details_screen.dart';

class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  List<Order> orders = [];
  bool isLoading = true;

  late final OrderService _orderService;

  @override
  void initState() {
    super.initState();
    _orderService = OrderService(supabase: Supabase.instance.client);
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    final profile = Provider.of<ProfileProvider>(
      context,
      listen: false,
    ).profile;
    if (profile == null) {
      setState(() => isLoading = false);
      return;
    }
    try {
      final data = await _orderService.fetchSellerOrders(profile.id);

      if (!mounted) return;

      setState(() {
        orders = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  String getSellerOrderStatus(Order order) {
    final items = order.items;

    if (items.every((i) => i.fulfillmentStatus == 'delivered_for_courier')) {
      return 'delivered_for_courier';
    } else if (items.any((i) => i.fulfillmentStatus == 'shipped')) {
      return 'shipped';
    } else if (items.any((i) => i.fulfillmentStatus == 'processing')) {
      return 'processing';
    } else {
      return 'pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      appBar: AppBar(title: const Text("Seller Orders")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : orders.isEmpty
          ? const Center(child: Text("No orders yet"))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: ListView.builder(
                itemCount: orders.length,
                itemBuilder: (context, index) {
                  final order = orders[index];

                  final myTotal = order.items.fold<double>(
                    0,
                    (sum, item) => sum + (item.price * item.quantity),
                  );

                  return Card(
                    elevation: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: isWide
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _orderInfo(order),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      "Rs ${myTotal.toStringAsFixed(0)}",
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 8),
                                    OrderStatusChip(
                                      status: getSellerOrderStatus(order),
                                    ),
                                    // ✅ ADD THIS (Admin Status)
                                    const SizedBox(height: 6),
                                    Text(
                                      "Admin: ${order.status}",
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.brown,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _orderInfo(order),
                                const SizedBox(height: 12),
                                Text(
                                  "Rs ${myTotal.toStringAsFixed(0)}",
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                OrderStatusChip(
                                  status: getSellerOrderStatus(order),
                                ),
                              ],
                            ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _orderInfo(Order order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          order.orderNumber,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          "Items: ${order.items.length}",
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () async {
            final updatedOrder = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SellerOrderDetailsScreen(order: order),
              ),
            );

            if (updatedOrder != null) {
              setState(() {
                final index = orders.indexWhere((o) => o.id == updatedOrder.id);
                if (index != -1) {
                  orders[index] = updatedOrder;
                }
              });
            }
          },
          child: const Text("View Details"),
        ),
      ],
    );
  }
}
