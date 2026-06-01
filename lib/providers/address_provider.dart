// ignore_for_file: unnecessary_null_comparison

import 'package:flutter/material.dart';
import 'package:roomloom/models/address.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AddressProvider with ChangeNotifier {
  final SupabaseClient supabase;
  List<Address> _addresses = [];

  AddressProvider({required this.supabase});

  List<Address> get addresses => _addresses;

  // Future<void> fetchAddresses() async {
  //   try {
  //     final user = supabase.auth.currentUser;
  //     if (user == null) {
  //       _addresses = [];
  //       notifyListeners();
  //       return;
  //     }

  //     final List<dynamic> res = await supabase
  //         .from('addresses')
  //         .select()
  //         .eq('user_id', user.id)
  //         .order('is_default', ascending: false);

  //     if (res != null) {
  //       _addresses = res
  //           .map((e) => Address.fromMap(e as Map<String, dynamic>))
  //           .toList();
  //     } else {
  //       _addresses = [];
  //     }
  //     notifyListeners();
  //   } catch (e) {
  //     debugPrint('fetchAddresses error: $e');
  //   }
  // }
  Future<void> fetchAddresses() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        _addresses = [];
        notifyListeners();
        return;
      }

      final List<dynamic> res = await supabase
          .from('addresses')
          .select()
          .eq('user_id', user.id)
          .order('is_default', ascending: false);

      _addresses = res
          .map((e) => Address.fromMap(e as Map<String, dynamic>))
          .toList();

      notifyListeners();

      debugPrint('Addresses fetched successfully: ${_addresses.length}');
    } catch (e, st) {
      debugPrint('fetchAddresses error: $e');
      debugPrintStack(stackTrace: st);

      _addresses = [];
      notifyListeners();
    }
  }

  Future<bool> addAddress(Address address) async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return false;

      // If marked default, clear other defaults
      if (address.isDefault) {
        await supabase
            .from('addresses')
            .update({'is_default': false})
            .eq('user_id', user.id);
      }

      final List<dynamic> res = await supabase.from('addresses').insert({
        'user_id': user.id,
        'label': address.label,
        'full_name': address.fullName,
        'phone': address.phone,
        'line1': address.line1,
        'line2': address.line2,
        'city': address.city,
        'postal_code': address.postalCode,
        'is_default': address.isDefault,
      }).select();

      if (res != null) {
        await fetchAddresses();
        return true;
      }
    } catch (e) {
      debugPrint('addAddress error: $e');
    }
    return false;
  }

  Future<bool> updateAddress(Address address) async {
    try {
      if (address.id == null) return false;
      final user = supabase.auth.currentUser;
      if (user == null) return false;

      if (address.isDefault) {
        await supabase
            .from('addresses')
            .update({'is_default': false})
            .eq('user_id', user.id);
      }

      final List<dynamic> res = await supabase
          .from('addresses')
          .update({
            'label': address.label,
            'full_name': address.fullName,
            'phone': address.phone,
            'line1': address.line1,
            'line2': address.line2,
            'city': address.city,
            'postal_code': address.postalCode,
            'is_default': address.isDefault,
          })
          .eq('id', address.id!) // isko dobara check kerna ha
          .select();

      if (res != null) {
        await fetchAddresses();
        return true;
      }
    } catch (e) {
      debugPrint('updateAddress error: $e');
    }
    return false;
  }

  Future<bool> deleteAddress(int? id) async {
    try {
      if (id == null) return false;
      final List<dynamic> res = await supabase
          .from('addresses')
          .delete()
          .eq('id', id)
          .select();
      if (res != null) {
        _addresses.removeWhere((a) => a.id == id);
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('deleteAddress error: $e');
    }
    return false;
  }

  Future<bool> setDefaultAddress(int id) async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return false;

      await supabase
          .from('addresses')
          .update({'is_default': false})
          .eq('user_id', user.id);

      final List<dynamic> res = await supabase
          .from('addresses')
          .update({'is_default': true})
          .eq('id', id)
          .select();

      if (res != null) {
        await fetchAddresses();
        return true;
      }
    } catch (e) {
      debugPrint('setDefaultAddress error: $e');
    }
    return false;
  }
}
