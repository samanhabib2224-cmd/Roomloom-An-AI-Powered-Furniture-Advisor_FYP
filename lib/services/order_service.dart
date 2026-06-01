// ignore_for_file: unnecessary_null_comparison, avoid_print

import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/order.dart';
import '../models/order_item.dart';

class OrderService {
  final SupabaseClient supabase;

  OrderService({required this.supabase});

  /// Fetch all orders for a user
  Future<List<Order>> fetchOrders(
    String userId, {
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      // Fetch orders with their items and nested furniture info
      final data = await supabase
          .from('orders')
          .select('''
            id,
            order_number,
            status,
            total_price,
            created_at,
            order_items(
              id,
              furniture_id,
              quantity,
              price,
              furniture(
                name,
                furniture_images(
                  image_url
                )
              )
            )
          ''')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (data == null) return [];

      // Supabase returns List<dynamic> for multiple rows
      return (data as List<dynamic>)
          .map((orderJson) => Order.fromJson(orderJson as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch orders: $e');
    }
  }

  /// Fetch all items for a specific order
  Future<List<OrderItem>> fetchOrderItems(int orderId) async {
    try {
      final data = await supabase
          .from('order_items')
          .select('''
            id,
            order_id,
            furniture_id,
            quantity,
            price,
            furniture(
              name,
              furniture_images(
                image_url
              )
            )
          ''')
          .eq('order_id', orderId);

      if (data == null) return [];

      return (data as List<dynamic>)
          .map(
            (itemJson) => OrderItem.fromJson(itemJson as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch order items: $e');
    }
  }

  Future<List<Order>> fetchSellerOrders(String sellerId) async {
    final itemsData = await supabase
        .from('order_items')
        .select('''
        id,
        order_id,
        furniture_id,
        quantity,
        price,
        fulfillment_status,
        orders (
          id,
          order_number,
          total_price,
          status,
          created_at
        ),
        furniture (
          name,
          furniture_images (
            image_url
          )
        )
      ''')
        .eq('seller_id', sellerId);

    final Map<int, Order> groupedOrders = {};

    for (final item in itemsData) {
      final orderData = item['orders'];
      if (orderData == null) continue;

      final orderId = orderData['id'];

      final orderItem = OrderItem.fromJson(item);

      if (!groupedOrders.containsKey(orderId)) {
        groupedOrders[orderId] = Order(
          id: orderId,
          orderNumber: orderData['order_number'],
          totalPrice: (orderData['total_price'] as num).toDouble(),
          status: orderData['status'],
          createdAt: DateTime.parse(orderData['created_at']),
          items: [],
        );
      }

      groupedOrders[orderId]!.items.add(orderItem);
    }

    return groupedOrders.values.toList();
  }

  Future<void> updateFulfillmentStatus(int itemId, String status) async {
    await supabase
        .from('order_items')
        .update({'fulfillment_status': status})
        .eq('id', itemId);
  }

  Future<void> notifySeller({
    required String sellerId,
    required String orderNumber,
  }) async {
    await supabase.from('notifications').insert({
      'user_id': sellerId,
      'title': 'New Order Placed 🛒',
      'message': 'You received a new order: $orderNumber',
    });
  }
}
