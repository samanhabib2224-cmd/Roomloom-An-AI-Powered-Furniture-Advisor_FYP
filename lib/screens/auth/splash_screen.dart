// ignore_for_file: unused_local_variable, use_build_context_synchronously

import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/providers/auth_provider.dart';
import 'package:roomloom/providers/profile_provider.dart';
import 'package:roomloom/providers/address_provider.dart';
import 'package:roomloom/screens/auth/signin_screen.dart';
import 'package:roomloom/screens/seller/seller_dashboard_screen.dart';
import 'package:roomloom/theme/app_layout.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _openAnim;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _openAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );

    _checkSessionAndPrefetch();
  }

  Future<void> _checkSessionAndPrefetch() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    await authProvider.checkAuthStatus();
    await Future.delayed(const Duration(milliseconds: 900));

    if (authProvider.isLoggedIn) {
      final profileProvider = Provider.of<ProfileProvider>(
        context,
        listen: false,
      );
      final addressProvider = Provider.of<AddressProvider>(
        context,
        listen: false,
      );

      await profileProvider.fetchProfile();
      await addressProvider.fetchAddresses();
    }

    await Future.delayed(const Duration(milliseconds: 400));

    _controller.forward();
    await Future.delayed(const Duration(milliseconds: 1100));

    if (!mounted) return;
    if (authProvider.isLoggedIn) {
      final profile = Provider.of<ProfileProvider>(
        context,
        listen: false,
      ).profile;

      if (profile != null && (profile.isBlocked || profile.suspicious)) {
        await authProvider.signOut(context);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SignInScreen()),
        );
        return;
      }

      if (profile?.role == 'seller') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const SellerDashboardScreen()),
        );
        return;
      }
    }

    // ✅ ALWAYS GO TO HOME (guest allowed)
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AppLayout()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    const doorColor = Color(0xFFE6D8C3);
    const borderColor = Color(0xFFD0C2AD);

    return Scaffold(
      backgroundColor: const Color(0xFFFDFBF7),
      body: Stack(
        children: [
          /// CENTER BRAND
          FadeTransition(
            opacity: _openAnim,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.chair_outlined,
                    size: 64,
                    color: Color(0xFF6D4C41),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'RoomLoom',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.4,
                      color: Color(0xFF3E2723),
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// LEFT DOOR (INWARD)
          AnimatedBuilder(
            animation: _openAnim,
            builder: (_, __) {
              return Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: size.width / 2,
                child: Transform(
                  alignment: Alignment.centerLeft,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(-pi / 2 * _openAnim.value),
                  child: _DoorPanel(
                    color: doorColor,
                    borderColor: borderColor,
                    isLeft: true,
                  ),
                ),
              );
            },
          ),

          /// RIGHT DOOR (INWARD)
          AnimatedBuilder(
            animation: _openAnim,
            builder: (_, __) {
              return Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: size.width / 2,
                child: Transform(
                  alignment: Alignment.centerRight,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(pi / 2 * _openAnim.value),
                  child: _DoorPanel(
                    color: doorColor,
                    borderColor: borderColor,
                    isLeft: false,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 🪵 DOOR PANEL WIDGET (HOUSE STYLE)
class _DoorPanel extends StatelessWidget {
  final Color color;
  final Color borderColor;
  final bool isLeft;

  const _DoorPanel({
    required this.color,
    required this.borderColor,
    required this.isLeft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 20,
            offset: Offset(6, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFEDE0CB),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 3.5),
          ),
          child: Column(
            children: [
              _panelSection(),
              const SizedBox(height: 14),
              _panelSection(isLarge: true),
              const SizedBox(height: 14),
              _panelSection(),
            ],
          ),
        ),
      ),
    );
  }

  /// 🪵 Carved Wooden Panel Section
  Widget _panelSection({bool isLarge = false}) {
    return Expanded(
      flex: isLarge ? 2 : 1,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFFDECDB4),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFCBB89E), width: 2),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(2, 3),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFB89E84), width: 2),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}
