// lib/screens/checkout/payment_screen.dart
// ignore_for_file: deprecated_member_use, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roomloom/models/cart_item.dart';
import 'package:roomloom/models/address.dart';
import 'package:roomloom/screens/customer/address_list_screen.dart';
import 'order_review_screen.dart';
import 'package:flutter/services.dart'; // for HapticFeedback

enum PaymentMethod { cod, online }

class PaymentScreen extends StatefulWidget {
  final List<CartItem> cartItems;
  final double totalAmount;
  final Address selectedAddress;

  const PaymentScreen({
    super.key,
    required this.cartItems,
    required this.totalAmount,
    required this.selectedAddress,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with SingleTickerProviderStateMixin {
  PaymentMethod? _method;

  @override
  void initState() {
    super.initState();
    _method = PaymentMethod.cod;
  }

  void _provideHaptic() {
    // subtle haptic on supported devices
    try {
      HapticFeedback.selectionClick();
    } catch (_) {}
  }

  void _changeAddress() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const AddressListScreen(isCheckout: true),
      ),
    );
    if (result is Address) {
      // Replace this screen with same screen but new address (keeps back stack tidy)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            cartItems: widget.cartItems,
            totalAmount: widget.totalAmount,
            selectedAddress: result,
          ),
        ),
      );
    }
  }

  Widget _buildStepper() {
    final primary = Colors.brown.shade700;
    Widget step(String label, bool active) {
      return Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: active ? primary : Colors.grey.shade300,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check,
              size: 16,
              color: active ? Colors.white : Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: active ? primary : Colors.grey,
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        step('Cart', true),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Divider(color: Colors.grey.shade300),
          ),
        ),
        step('Address', true),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Divider(color: Colors.grey.shade300),
          ),
        ),
        step('Payment', true),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Divider(color: Colors.grey.shade300),
          ),
        ),
        step('Review', false),
      ],
    );
  }

  Widget _addressCard() {
    final a = widget.selectedAddress;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.location_on_outlined, color: Colors.brown.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.label,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${a.fullName} • ${a.phone}',
                    style: GoogleFonts.poppins(fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${a.line1}${a.line2 != null && a.line2!.isNotEmpty ? ', ${a.line2}' : ''}, ${a.city} ${a.postalCode ?? ''}',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _changeAddress,
              child: Text(
                'Change',
                style: GoogleFonts.poppins(color: Colors.brown.shade700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _paymentCard({
    required PaymentMethod method,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final selected = _method == method;
    final primary = Colors.brown.shade700;

    // scale value when selected
    final scale = selected ? 1.02 : 1.0;

    return AnimatedScale(
      scale: scale,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? Colors.orange.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? primary : Colors.grey.shade200,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: primary.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              setState(() => _method = method);
              _provideHaptic();
            },
            splashColor: Colors.brown.shade100.withOpacity(0.3),
            highlightColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: selected ? primary : Colors.grey.shade100,
                    child: Icon(
                      icon,
                      color: selected ? Colors.white : Colors.brown.shade700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) =>
                        ScaleTransition(scale: anim, child: child),
                    child: selected
                        ? Icon(
                            Icons.check_circle,
                            key: const ValueKey('selected'),
                            color: primary,
                          )
                        : Icon(
                            Icons.chevron_right,
                            key: const ValueKey('unselected'),
                            color: Colors.grey.shade400,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _continueToReview() {
    if (_method == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a payment method')),
      );
      return;
    }
    final pm = _method == PaymentMethod.cod ? 'COD' : 'ONLINE_PLACEHOLDER';
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderReviewScreen(
          cartItems: widget.cartItems,
          totalAmount: widget.totalAmount,
          selectedAddress: widget.selectedAddress,
          paymentMethod: pm,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Colors.brown.shade700;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Checkout - Payment',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: primary,
      ),
      body: Column(
        children: [
          Padding(padding: const EdgeInsets.all(12), child: _buildStepper()),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),
                  Text(
                    'Shipping',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _addressCard(),
                  const SizedBox(height: 16),
                  Text(
                    'Payment Method',
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _paymentCard(
                    method: PaymentMethod.cod,
                    icon: Icons.money,
                    title: 'Cash on Delivery',
                    subtitle: 'Pay when your furniture arrives',
                  ),
                  const SizedBox(height: 12),
                  _paymentCard(
                    method: PaymentMethod.online,
                    icon: Icons.credit_card,
                    title: 'Online Payment',
                    subtitle: 'Secure online payment',
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 18,
                        color: Colors.grey[700],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Secure checkout — Currently payment details are simulated via demo version',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.grey[700],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Items: ${widget.cartItems.length}',
                                  style: GoogleFonts.poppins(fontSize: 13),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Subtotal',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Rs. ${widget.totalAmount.toStringAsFixed(2)}',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 90),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total',
                        style: GoogleFonts.poppins(color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Rs. ${widget.totalAmount.toStringAsFixed(2)}',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 170,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _continueToReview,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Continue',
                      style: GoogleFonts.poppins(fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
