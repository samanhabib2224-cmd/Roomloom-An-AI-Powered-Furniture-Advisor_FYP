// ignore_for_file: constant_identifier_names

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/admin/admin_theme.dart';
import 'package:roomloom/admin/providers/admin_customer_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth/auth_gate.dart';

// Put your project values here
const String SUPABASE_URL = 'https://toyyujxkhvybhdrsbcar.supabase.co';
const String SUPABASE_ANON_KEY =
    'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRveXl1anhraHZ5YmhkcnNiY2FyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTk3NDQ0MTQsImV4cCI6MjA3NTMyMDQxNH0.WfLTk3xSCRYSaIMYxaChJuWAMtrwMRp6RPdOkSOOEjQ';
// your anon key

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: SUPABASE_URL, anonKey: SUPABASE_ANON_KEY);
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) =>
              AdminCustomerProvider(supabase: Supabase.instance.client),
        ),
      ],
      child: MaterialApp(
        title: 'RoomLoom Admin',
        debugShowCheckedModeBanner: false,
        theme: AdminTheme.theme(),
        home: const AuthGate(),
      ),
    );
  }
}
