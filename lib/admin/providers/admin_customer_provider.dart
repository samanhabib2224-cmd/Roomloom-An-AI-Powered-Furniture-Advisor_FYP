import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminCustomerProvider extends ChangeNotifier {
  final SupabaseClient supabase;
  AdminCustomerProvider({required this.supabase});

  bool loading = false;
  List<Map<String, dynamic>> customers = [];

  Future<void> markSuspicious() async {
    try {
      await supabase.rpc('mark_suspicious_customers');
    } catch (e) {
      debugPrint('markSuspicious error: $e');
    }
  }

  Future<void> fetchCustomers() async {
    loading = true;
    notifyListeners();

    try {
      final data = await supabase
          .from('admin_customer_stats')
          .select()
          .order('total_orders', ascending: false);

      customers = List<Map<String, dynamic>>.from(data);
    } catch (e) {
      debugPrint('fetchCustomers error: $e');
    }

    loading = false;
    notifyListeners();
  }

  Future<void> toggleBlock(String id, bool blocked) async {
    try {
      await supabase
          .from('profiles')
          .update({'is_blocked': !blocked})
          .eq('id', id);

      await fetchCustomers();
    } catch (e) {
      debugPrint('toggleBlock error: $e');
    }
  }

  Future<void> deleteCustomer(String id) async {
    try {
      await supabase.from('profiles').delete().eq('id', id);
      await fetchCustomers();
    } catch (e) {
      debugPrint('deleteCustomer error: $e');
    }
  }
}
