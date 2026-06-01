// ignore_for_file: unnecessary_null_comparison, unnecessary_cast

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/category.dart';
import '../models/furniture.dart';

class SupabaseService {
  final supabase = Supabase.instance.client;

  Future<List<Category>> fetchCategories() async {
    final response = await supabase.from('categories').select();
    return (response as List).map((data) => Category.fromJson(data)).toList();
  }

  // Future<List<Furniture>> fetchFeaturedFurniture() async {
  //   final response = await supabase
  //       .from('furniture')
  //       .select('*, categories(name), furniture_images(image_url)')
  //       .eq('is_featured', true)
  //       .eq('is_active', true);

  //   final list = (response as List)
  //       .map((data) => Furniture.fromJson(data))
  //       .toList();

  //   list.shuffle(); // 🔥 RANDOMIZE

  //   return list.take(6).toList(); // sirf 6 return karo
  // }
  Future<List<Furniture>> fetchFeaturedFurniture(int offset) async {
    final response = await supabase
        .from('furniture')
        .select('*, categories(name), furniture_images(image_url)')
        .eq('is_featured', true)
        .eq('is_active', true);

    final list = (response as List)
        .map((data) => Furniture.fromJson(data))
        .toList();

    // 👉 stable order (important for smooth UI)
    list.sort((a, b) => a.id.compareTo(b.id));

    // 👉 smart rotation instead of shuffle
    if (list.isEmpty) return [];

    final start = offset % list.length;

    final rotated = [...list.sublist(start), ...list.sublist(0, start)];

    return rotated.take(6).toList();
  }

  // 🪑 Fetch New Furniture
  Future<List<Furniture>> getNewFurniture() async {
    final response = await supabase
        .from('furniture')
        .select(
          'id, name, price, quality, is_featured, created_at, condition, category_id, furniture_images(image_url)',
        )
        .eq('condition', 'new');

    return (response as List<dynamic>)
        .map((item) => Furniture.fromJson(item))
        .toList();
  }

  // ✅ Seller ke liye products fetch karne ka method
  Future<List<Furniture>> fetchSellerProducts() async {
    final sellerId = supabase.auth.currentUser!.id;

    final response = await supabase
        .from('furniture')
        .select('*, furniture_images(*)')
        .eq('seller_id', sellerId);

    return (response as List).map((json) => Furniture.fromJson(json)).toList();
  }

  /// 🔹 Fetch Seller Profile (JOIN with profiles table)
  Future<Map<String, dynamic>> fetchFullProfile(String userId) async {
    final data = await supabase
        .from('seller_profiles')
        .select('*, profiles(*)')
        .eq('id', userId)
        .single();

    return data;
  }

  /// 🔹 Update Seller Profile (store data)
  Future<void> updateSellerProfile({
    required String userId,
    required String storeName,
    required String storeAddress,
    required String city,
  }) async {
    await supabase
        .from('seller_profiles')
        .update({
          'store_name': storeName,
          'store_address': storeAddress,
          'city': city,
        })
        .eq('id', userId);
  }

  /// 🔹 Update Phone (profiles table)
  Future<void> updatePhone({
    required String userId,
    required String phone,
  }) async {
    await supabase.from('profiles').update({'phone': phone}).eq('id', userId);
  }

  /// 🔹 Generate Signed URLs (PRIVATE BUCKET FIX)
  Future<Map<String, String>> getSignedUrls(Map seller) async {
    final Map<String, String> urls = {};

    for (final key in [
      'store_photo',
      'cnic_front',
      'cnic_back',
      'trade_license',
    ]) {
      final fullUrl = seller[key];
      if (fullUrl == null) continue;

      final path = Uri.parse(fullUrl).path.split('/seller-documents/').last;

      final signed = await supabase.storage
          .from('seller-documents')
          .createSignedUrl(path, 3600);

      urls[key] = signed;
    }

    return urls;
  }
}

// =====================================================
//              ADMIN SUPABASE SERVICE
// =====================================================

class AdminSupabaseService {
  final supabase = Supabase.instance.client;

  // ---------------- Search Orders ----------------
  Future<List<Map<String, dynamic>>> searchOrders({
    String? search,
    //DateTimeRange? range,
  }) async {
    final s = (search ?? '').trim();
    final sNoHash = s.replaceAll('#', '');
    List<Map<String, dynamic>> rows = [];

    // Build base query
    PostgrestFilterBuilder query = supabase.from('orders').select();

    try {
      // 1️⃣ Try searching including #
      if (s.isNotEmpty) {
        final resp1 = await query.ilike('order_number', '%$s%');
        if (resp1 != null && (resp1 as List).isNotEmpty) {
          rows = (resp1 as List).cast<Map<String, dynamic>>();
        } else {
          // 2️⃣ Fallback: try without #
          final resp2 = await query.ilike('order_number', '%$sNoHash%');
          if (resp2 != null && (resp2 as List).isNotEmpty) {
            rows = (resp2 as List).cast<Map<String, dynamic>>();
          }
        }
      } else {
        // If search is empty, just return by date range
        final resp = await query;
        if (resp != null) rows = (resp as List).cast<Map<String, dynamic>>();
      }
    } catch (e, st) {
      debugPrint('searchOrders error: $e\n$st');
    }
    return rows;
  }

  // ---------------- Search Products (Furniture) ----------------
  Future<List<Map<String, dynamic>>> searchProducts({String? search}) async {
    List<Map<String, dynamic>> rows = [];
    try {
      var query = supabase.from('furniture').select();

      // Text search on name or description
      if (search != null && search.isNotEmpty) {
        final s = search.trim();
        query = query.or('name.ilike.%$s%,description.ilike.%$s%');
      }
      final res = await query;
      if (res != null) {
        rows = (res as List).map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e, st) {
      debugPrint('searchProducts error: $e\n$st');
    }
    return rows;
  }

  // ---------------- Search Customers (Profiles) ----------------
  Future<List<Map<String, dynamic>>> searchCustomers({String? search}) async {
    List<Map<String, dynamic>> rows = [];
    try {
      var query = supabase.from('profiles').select();

      // Text search on name or email
      if (search != null && search.isNotEmpty) {
        final s = search.trim();
        query = query.or('name.ilike.%$s%,email.ilike.%$s%');
      }

      final res = await query;
      if (res != null) {
        rows = (res as List).map((e) => Map<String, dynamic>.from(e)).toList();
      }
    } catch (e, st) {
      debugPrint('searchCustomers error: $e\n$st');
    }
    return rows;
  }
}
