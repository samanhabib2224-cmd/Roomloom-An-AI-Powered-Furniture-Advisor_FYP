// ignore_for_file: prefer_const_constructors

import 'package:flutter/material.dart';
import 'package:roomloom/providers/address_provider.dart';
import 'package:roomloom/providers/profile_provider.dart';
import 'package:roomloom/screens/auth/signin_screen.dart';
import 'package:roomloom/screens/auth/splash_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/auth/signup_screen.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/providers/auth_provider.dart';

void main() async {
  // Flutter binding ensure karo (zaroori for async init)
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase init
  await Supabase.initialize(
    url:
        'https://toyyujxkhvybhdrsbcar.supabase.co', // apna Supabase URL yahan dalna
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRveXl1anhraHZ5YmhkcnNiY2FyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTk3NDQ0MTQsImV4cCI6MjA3NTMyMDQxNH0.WfLTk3xSCRYSaIMYxaChJuWAMtrwMRp6RPdOkSOOEjQ',
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(),
        ), //  Provider added
        ChangeNotifierProvider(
          create: (_) => ProfileProvider(supabase: Supabase.instance.client),
        ),
        ChangeNotifierProvider(
          create: (_) => AddressProvider(supabase: Supabase.instance.client),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'RoomLoom App',
        theme: AppTheme.lightTheme,
        home: SplashScreen(),
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case '/signin':
              return MaterialPageRoute(builder: (_) => const SignInScreen());
            case '/signup':
              return MaterialPageRoute(builder: (_) => const SignUpScreen());
            default:
              return MaterialPageRoute(builder: (_) => const SignInScreen());
          }
        },
      ),
    );
  }
}
