// ignore_for_file: unnecessary_null_comparison, unnecessary_type_check

import 'package:roomloom/models/cart_item.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CartService {
  final SupabaseClient supabase;

  CartService({required this.supabase});
  Future<List<CartItem>> fetchCartItems(String userId) async {
    final response =
        await supabase
                .from('cart')
                .select(
                  '*, furniture(id, name, price, furniture_images (image_url))',
                )
                .eq('user_id', userId)
            as List<dynamic>;

    return response.map((e) {
      final furniture = e['furniture'] as Map<String, dynamic>?;

      // prefer price_at_purchase, else furniture.price
      final priceVal =
          e['price_at_purchase'] ??
          (furniture != null ? furniture['price'] : 0);
      final price = double.parse(priceVal.toString());

      // image: if nested furniture_images exists, choose first
      String? imageUrl;
      try {
        final imgs = (furniture?['furniture_images'] as List?) ?? [];
        if (imgs.isNotEmpty && imgs.first['image_url'] != null) {
          imageUrl = imgs.first['image_url'] as String;
        }
      } catch (_) {
        imageUrl = null;
      }

      return CartItem(
        id: e['id'] as int,
        furnitureId: furniture != null
            ? furniture['id'] as int
            : (e['furniture_id'] as int),
        name: furniture != null
            ? furniture['name'] as String
            : (e['name'] ?? 'Unnamed'),
        price: price,
        imageUrl: imageUrl,
        quantity: e['quantity'] as int,
      );
    }).toList();
  }

  // lib/services/cart_service.dart (only the method replacement)
  Future<void> addToCart(String userId, CartItem item) async {
    // 1) get current furniture price from furniture table
    final furnitureResp = await supabase
        .from('furniture')
        .select('id, price')
        .eq('id', item.furnitureId)
        .maybeSingle();

    final currentPrice = furnitureResp != null
        ? double.parse((furnitureResp['price'] ?? 0).toString())
        : item.price;

    // 2) check existing cart row for this user+furniture
    final existing = await supabase
        .from('cart')
        .select()
        .eq('user_id', userId)
        .eq('furniture_id', item.furnitureId)
        .maybeSingle();

    if (existing != null) {
      // update quantity (do not change price_at_purchase if already set)
      final currentQty = existing['quantity'] as int? ?? 0;
      await supabase
          .from('cart')
          .update({
            'quantity': currentQty + item.quantity,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('user_id', userId)
          .eq('furniture_id', item.furnitureId);
    } else {
      // insert with price snapshot and created_at
      await supabase.from('cart').insert({
        'user_id': userId,
        'furniture_id': item.furnitureId,
        'quantity': item.quantity,
        'price_at_purchase': currentPrice,
        'status': 'open',
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  Future<void> removeFromCart(int cartId) async {
    await supabase.from('cart').delete().eq('id', cartId);
  }

  Future<void> updateQuantity(int cartId, int quantity) async {
    await supabase.from('cart').update({'quantity': quantity}).eq('id', cartId);
  }

  Future<double> getTotalAmount(String userId) async {
    final items = await fetchCartItems(userId);
    double total = 0.0;
    for (final item in items) {
      total += item.totalPrice; // totalPrice = price * quantity
    }
    return total;
  }
}
