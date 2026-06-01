// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/order.dart';
import '../../services/order_service.dart';

class SellerOrderDetailsScreen extends StatefulWidget {
  final Order order;

  const SellerOrderDetailsScreen({super.key, required this.order});

  @override
  State<SellerOrderDetailsScreen> createState() =>
      _SellerOrderDetailsScreenState();
}

class _SellerOrderDetailsScreenState extends State<SellerOrderDetailsScreen> {
  late final OrderService _orderService;

  @override
  void initState() {
    super.initState();
    _orderService = OrderService(supabase: Supabase.instance.client);
  }

  bool isSaving = false;
  String getSellerOrderStatus() {
    final items = widget.order.items;

    if (items.every((i) => i.fulfillmentStatus == 'delivered_for_courier')) {
      return 'Delivered to Courier';
    } else if (items.any((i) => i.fulfillmentStatus == 'shipped')) {
      return 'Shipped';
    } else if (items.any((i) => i.fulfillmentStatus == 'processing')) {
      return 'Processing';
    } else {
      return 'Pending';
    }
  }

  Future<void> _updateStatus(int itemId, String value) async {
    setState(() => isSaving = true);

    await _orderService.updateFulfillmentStatus(itemId, value);

    final item = widget.order.items.firstWhere((i) => i.id == itemId);
    item.fulfillmentStatus = value;
    setState(() => isSaving = false);

    // notify parent screen
    Navigator.pop(context, widget.order);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.order.orderNumber)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            _sectionTitle("Order Info"),
            Text("Admin Current Status: ${widget.order.status}"),
            Text("Status: ${getSellerOrderStatus()}"),
            const SizedBox(height: 24),
            _sectionTitle("My Items"),
            const SizedBox(height: 12),
            ...widget.order.items.map((item) {
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.furnitureName ?? 'Unknown Item',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text("Qty: ${item.quantity}"),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        value: item.fulfillmentStatus,
                        decoration: const InputDecoration(
                          labelText: "Fulfillment Status",
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'pending',
                            child: Text('Pending'),
                          ),
                          DropdownMenuItem(
                            value: 'processing',
                            child: Text('Processing'),
                          ),
                          DropdownMenuItem(
                            value: 'shipped',
                            child: Text('Shipped'),
                          ),
                          DropdownMenuItem(
                            value: 'delivered_for_courier',
                            child: Text('Delivered to Courier'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            _updateStatus(item.id, value);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Text(text, style: Theme.of(context).textTheme.titleLarge);
  }
}
