// ignore_for_file: use_build_context_synchronously, empty_catches

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
//import '../screens/home/home_screen.dart';
import '../screens/auth/signin_screen.dart';

class AuthProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;

  User? _user;
  User? get user => _user;

  StreamSubscription<AuthState>? _authSub;
  bool _disposed = false;

  AuthProvider() {
    // Start the listener immediately (it's fine). Notifications are done safely.
    _initAuthListener();

    // We can check current session now (checkAuthStatus uses safe notify).
    // It's okay if other widgets call checkAuthStatus during initState; safe notify prevents the exception.
    checkAuthStatus();
  }

  // Safe notify helper: if framework is building, schedule notify for after the frame.
  void _safeNotifyListeners() {
    if (_disposed) return;

    final phase = SchedulerBinding.instance.schedulerPhase;
    // If app is idle (no build in progress), notify immediately.
    if (phase == SchedulerPhase.idle) {
      try {
        notifyListeners();
      } catch (_) {
        // swallow; scheduling below as fallback
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_disposed) notifyListeners();
        });
      }
    } else {
      // Build is in progress -> notify after first frame to avoid the "during build" error.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed) notifyListeners();
      });
    }
  }

  /// 🔹 Listen for auth state changes automatically (login/logout)
  void _initAuthListener() {
    _authSub?.cancel();
    _authSub = _supabase.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      final newIsLoggedIn = session != null;
      final newUser = session?.user;

      // if state changed, update and notify (safely)
      if (newIsLoggedIn != _isLoggedIn || newUser?.id != _user?.id) {
        _isLoggedIn = newIsLoggedIn;
        _user = newUser;
        _safeNotifyListeners();
      }
    });
  }

  /// 🔹 Check current session on startup
  Future<void> checkAuthStatus() async {
    try {
      final session = _supabase.auth.currentSession;
      final newIsLoggedIn = session != null;
      final newUser = session?.user;

      if (newIsLoggedIn != _isLoggedIn || newUser?.id != _user?.id) {
        _isLoggedIn = newIsLoggedIn;
        _user = newUser;
        _safeNotifyListeners();
      }
    } catch (e) {}
  }

  /// 🔹 Sign In with Supabase + error handling + navigation
  Future<bool> signIn(
    String email,
    String password,
    BuildContext context,
  ) async {
    try {
      _isLoading = true;
      _safeNotifyListeners();

      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.session != null) {
        _user = response.user;

        // Fetch profile immediately
        final profileData = await _supabase
            .from('profiles')
            .select()
            .eq('id', _user!.id)
            .maybeSingle();

        if (profileData != null) {
          final isBlocked = profileData['is_blocked'] == true;
          final isSuspicious = profileData['suspicious'] == true;
          final role = profileData['role'] ?? 'customer'; //check
          final sellerStatus = profileData['seller_status'] ?? 'none'; //check

          if (isBlocked || isSuspicious) {
            await _supabase.auth.signOut();

            // Show warning dialog instead of snackbar
            if (context.mounted) {
              await showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(
                    isBlocked ? 'Account Blocked' : 'Account Suspicious',
                  ),
                  content: Text(
                    isBlocked
                        ? 'Your account has been blocked by admin. Contact admin.'
                        : 'Your account has been marked as suspicious. Contact admin.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }

            _isLoggedIn = false;
            _user = null;
            _safeNotifyListeners();
            return false;
          }
          // 2️⃣ Seller verification check (NEW)
          if (role == 'seller' && sellerStatus != 'verified') {
            await _supabase.auth.signOut();
            if (context.mounted) {
              await showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Seller Not Verified'),
                  content: const Text(
                    'Your seller account is under verification by admin.\n'
                    'You will be notified via email once approved.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }
            _isLoggedIn = false;
            _user = null;
            _safeNotifyListeners();
            return false;
          }
        }

        _isLoggedIn = true;
        _safeNotifyListeners();

        return true;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid email or password')),
        );
        return false;
      }
    } on AuthException catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      return false;
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unexpected error: $e')));
      return false;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  // 🔹 Sign Up function
  Future<bool> signUp(
    String email,
    String password,
    String name,
    BuildContext context,
  ) async {
    try {
      _isLoading = true;
      _safeNotifyListeners();

      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'name': name, 'role': 'customer'},
      );

      if (response.user != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Account created! Please verify your email.'),
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SignInScreen()),
        );
        return true;
      }

      return false;
    } on AuthException catch (error) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      return false;
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unexpected error: $e')));
      return false;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// 🔹 Sign Out with feedback
  Future<void> signOut(BuildContext context) async {
    try {
      await _supabase.auth.signOut();
      _isLoggedIn = false;
      _user = null;
      _safeNotifyListeners();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Logged out successfully')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error signing out: $e')));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    super.dispose();
  }
}
