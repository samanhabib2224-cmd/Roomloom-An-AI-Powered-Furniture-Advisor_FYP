// lib/admin/auth/auth_gate.dart
// ignore_for_file: unnecessary_null_comparison, unnecessary_type_check

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../screens/admin_login_screen.dart';
import '../layout/admin_layout.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final supabase = Supabase.instance.client;
  StreamSubscription? _sub; // use a nullable, untyped subscription (safe)
  bool _loading = true;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkSession();

    // DON'T cast the listener return — just store the subscription.
    // This is robust across different supabase_flutter versions.
    _sub = supabase.auth.onAuthStateChange.listen((event) {
      // event can be different shapes on different versions; we just re-check session.
      _checkSession();
    });
  }

  Future<void> _checkSession() async {
    setState(() => _loading = true);

    final session = supabase.auth.currentSession;
    if (session == null || session.user == null) {
      _isAdmin = false;
      if (mounted) setState(() => _loading = false);
      return;
    }

    final userId = session.user.id;
    try {
      final resp = await supabase
          .from('profiles')
          .select('role')
          .eq('id', userId)
          .single()
          .maybeSingle();

      if (resp == null) {
        _isAdmin = false;
      } else if (resp is Map && resp.containsKey('role')) {
        _isAdmin = resp['role'] == 'admin';
      } else {
        _isAdmin = false;
      }
    } catch (e) {
      debugPrint('AuthGate: role check error: $e');
      _isAdmin = false;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    // cancel safely if non-null
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return _isAdmin ? const AdminLayout() : const AdminLoginScreen();
  }
}
