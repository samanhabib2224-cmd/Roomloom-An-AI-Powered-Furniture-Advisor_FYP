// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/order.dart';
import '../admin_theme.dart';
import '../services/admin_order_service.dart';
import '../widgets/order_status_chip.dart';

class AdminOrderDetailsScreen extends StatefulWidget {
  final Order order;
  const AdminOrderDetailsScreen({super.key, required this.order});

  @override
  State<AdminOrderDetailsScreen> createState() =>
      _AdminOrderDetailsScreenState();
}

class _AdminOrderDetailsScreenState extends State<AdminOrderDetailsScreen> {
  late String status;
  late AdminOrderService service;

  final List<String> statuses = [
    'pending',
    'processing',
    'shipped',
    'out for delivery',
    'delivered',
    'cancelled',
  ];

  @override
  void initState() {
    super.initState();
    status = widget.order.status;
    service = AdminOrderService(supabase: Supabase.instance.client);
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;

    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AppBar(title: Text(o.orderNumber)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _cardSection(
              title: 'Order Summary',
              children: [
                _row('Order #', o.orderNumber),
                _row('Order Date', DateFormat.yMMMd().format(o.createdAt)),
                _row('Total Items', o.totalItems.toString()),
                _row('Total Price', 'Rs ${o.totalPrice.toStringAsFixed(0)}'),
              ],
            ),

            _cardSection(
              title: 'Customer Details',
              children: [
                _row('Name', o.customerName),
                _row('Email', o.customerEmail),
              ],
            ),

            _cardSection(
              title: 'Shipping Address',
              children: o.shippingAddress == null
                  ? [Text('-', style: AdminTheme.tableCell)]
                  : [
                      _row('Full Name', o.shippingAddress!.fullName),
                      _row('Phone', o.shippingAddress!.phone),
                      _row('Address Line 1', o.shippingAddress!.line1),

                      if (o.shippingAddress!.line2 != null &&
                          o.shippingAddress!.line2!.isNotEmpty)
                        _row('Address Line 2', o.shippingAddress!.line2!),

                      _row('City', o.shippingAddress!.city),
                      _row('Postal Code', o.shippingAddress!.postalCode ?? '-'),
                    ],
            ),

            _cardSection(
              title: 'Payment Information',
              children: [
                _row('Payment Method', o.paymentMethod ?? 'COD'),
                _row('Transaction Status', o.transactionStatus ?? 'Pending'),
              ],
            ),

            _cardSection(
              title: 'Ordered Products',
              children: o.items.map((item) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: item.furnitureThumbnail != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            item.furnitureThumbnail!,
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Icon(Icons.chair),
                  title: Text(item.furnitureName ?? ''),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Quantity: ${item.quantity}'),

                      const SizedBox(height: 4),

                      // ✅ ADD THIS LINE (IMPORTANT)
                      Text(
                        'Item Status: ${item.fulfillmentStatus}',
                        style: TextStyle(fontSize: 15, color: Colors.grey[600]),
                      ),
                    ],
                  ),

                  trailing: Text(
                    'Rs ${item.price.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                );
              }).toList(),
            ),

            _cardSection(
              title: 'Update Order Status',
              children: [
                OrderStatusChip(status: status),
                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  value: status,
                  decoration: InputDecoration(
                    labelText: 'Order Status',
                    prefixIcon: const Icon(Icons.sync),
                  ),
                  items: statuses
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s.toUpperCase()),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => status = v!),
                ),

                const SizedBox(height: 20),

                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: AdminTheme.ctaGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                    ),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (_) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          backgroundColor: Colors.white,
                          title: Text(
                            'Confirm Status Update',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: Colors.black87,
                            ),
                          ),
                          content: Text(
                            'Change order status to "${status.toUpperCase()}"?',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.black54,
                            ),
                          ),
                          actionsPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          actionsAlignment: MainAxisAlignment.spaceBetween,
                          actions: [
                            // Wrap buttons in Expanded + Row for equal spacing
                            SizedBox(
                              width: double.infinity,
                              child: Row(
                                children: [
                                  // Cancel Button
                                  Expanded(
                                    child: TextButton(
                                      onPressed: () =>
                                          Navigator.pop(context, false),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'Cancel',
                                        style: TextStyle(
                                          color: Colors.grey,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  // Confirm Button with Theme Gradient
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          Navigator.pop(context, true),
                                      style: ElevatedButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.black26,
                                        elevation: 4,
                                      ),
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          gradient: AdminTheme
                                              .ctaGradient, // <-- your theme gradient
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Container(
                                          alignment: Alignment.center,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                          ),
                                          child: const Text(
                                            'Confirm',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );

                      if (confirmed == true) {
                        await service.updateOrderStatus(o.id, status);
                        Navigator.pop(context);
                      }
                    },

                    child: const Text(
                      'Save Changes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // -----------------------
  // REUSABLE UI HELPERS
  // -----------------------

  Widget _cardSection({required String title, required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: AdminTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AdminTheme.heading.copyWith(fontSize: 18)),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 150, child: Text(label, style: AdminTheme.label)),
          Expanded(child: Text(value, style: AdminTheme.tableCell)),
        ],
      ),
    );
  }
}
