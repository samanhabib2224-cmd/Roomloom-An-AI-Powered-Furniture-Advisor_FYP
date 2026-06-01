import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminCustomerDetailsProvider extends ChangeNotifier {
  final SupabaseClient supabase = Supabase.instance.client;

  bool loading = true;

  Map<String, dynamic>? profile;
  List<Map<String, dynamic>> addresses = [];
  List<Map<String, dynamic>> orders = [];

  Future<void> fetchCustomer(String customerId) async {
    loading = true;
    notifyListeners();

    try {
      profile = await supabase
          .from('profiles')
          .select('*')
          .eq('id', customerId)
          .single();

      addresses = List<Map<String, dynamic>>.from(
        await supabase
            .from('addresses')
            .select('*')
            .eq('user_id', customerId)
            .order('created_at'),
      );

      orders = List<Map<String, dynamic>>.from(
        await supabase
            .from('orders')
            .select('*')
            .eq('user_id', customerId)
            .order('created_at', ascending: false),
      );
    } catch (e) {
      debugPrint('Customer detail error: $e');
    }

    loading = false;
    notifyListeners();
  }
}
