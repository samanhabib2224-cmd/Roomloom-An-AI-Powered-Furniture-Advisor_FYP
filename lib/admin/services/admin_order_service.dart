import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/order.dart';

class AdminOrderService {
  final SupabaseClient supabase;

  AdminOrderService({required this.supabase});

  /// 🔹 Fetch ALL orders with COMPLETE details (ADMIN)
  Future<List<Order>> fetchAllOrders() async {
    final data = await supabase
        .from('orders')
        .select('''
          *,

          addresses(
            id,
            full_name,
            phone,
            line1,
            line2,
            city,
            postal_code
          ),

          order_items(
            id,
            quantity,
            price,
            fulfillment_status, 

            furniture(
              id,
              name,
              furniture_images(
                image_url
              )
            )
          )
        ''')
        .order('created_at', ascending: false);

    final List<Map<String, dynamic>> ordersData = (data as List)
        .cast<Map<String, dynamic>>();

    /// 🔹 MANUAL PROFILE FETCH (Supabase v2 style)
    for (final order in ordersData) {
      final userId = order['user_id'];

      if (userId != null) {
        try {
          final profile = await supabase
              .from('profiles')
              .select('id, name, email')
              .eq('id', userId)
              .single(); // ✅ returns Map directly

          order['profiles'] = profile;
        } catch (e) {
          order['profiles'] = null;
        }
      }
    }

    return ordersData.map((e) => Order.fromJson(e)).toList();
  }

  /// 🔹 Update order status (ADMIN CONTROL)
  Future<void> updateOrderStatus(int orderId, String status) async {
    // 1️⃣ Update order status
    await supabase.from('orders').update({'status': status}).eq('id', orderId);

    // 2️⃣ Get order details
    final order = await supabase
        .from('orders')
        .select('order_number')
        .eq('id', orderId)
        .single();

    // 3️⃣ Get all sellers of this order
    final items = await supabase
        .from('order_items')
        .select('seller_id')
        .eq('order_id', orderId);

    final orderNumber = order['order_number'];

    // 4️⃣ Send notification to each seller
    for (var item in items) {
      final sellerId = item['seller_id'];
      if (sellerId == null) continue;

      await supabase.from('notifications').insert({
        'user_id': sellerId,
        'title': 'Order Updated By Admin 📦',
        'message': 'Order $orderNumber is now $status',
      });
    }
  }
}
