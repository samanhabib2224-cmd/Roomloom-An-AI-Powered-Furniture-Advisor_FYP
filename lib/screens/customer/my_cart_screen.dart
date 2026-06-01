// lib/screens/customer/my_cart_screen.dart
// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roomloom/screens/checkout/payment_screen.dart';
import 'package:roomloom/screens/customer/address_list_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:roomloom/models/cart_item.dart';
import 'package:roomloom/services/cart_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final SupabaseClient supabase;
  late final CartService cartService;

  List<CartItem> cartItems = [];
  bool isLoading = true;
  double totalAmount = 0.0;

  @override
  void initState() {
    super.initState();
    supabase = Supabase.instance.client; // safe direct client
    cartService = CartService(supabase: supabase);
    // call fetch after first frame to avoid possible build-time races
    WidgetsBinding.instance.addPostFrameCallback((_) => fetchCart());
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> fetchCart() async {
    if (!mounted) return;
    setState(() => isLoading = true);

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      // user not logged in — show empty state
      if (!mounted) return;
      setState(() {
        cartItems = [];
        totalAmount = 0.0;
        isLoading = false;
      });
      return;
    }

    try {
      final items = await cartService.fetchCartItems(userId);
      final total = await cartService.getTotalAmount(userId);

      if (!mounted) return;
      setState(() {
        cartItems = items;
        totalAmount = total;
        isLoading = false;
      });
    } catch (e, st) {
      // optional: log error
      // ignore: avoid_print
      print('Cart fetch error: $e\n$st');
      if (!mounted) return;
      setState(() {
        cartItems = [];
        totalAmount = 0.0;
        isLoading = false;
      });
    }
  }

  Future<void> updateQuantity(CartItem item, int newQty) async {
    if (newQty < 1) return;
    await cartService.updateQuantity(item.id, newQty);
    await fetchCart();
  }

  Future<void> removeItem(CartItem item) async {
    await cartService.removeFromCart(item.id);
    await fetchCart();
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.shopping_cart_outlined,
              size: 84,
              color: Colors.brown.shade200,
            ),
            const SizedBox(height: 16),
            Text(
              'Your cart is empty',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Browse items to see them here.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartTile(CartItem item) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Row(
          children: [
            // thumbnail (fixed size)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 88,
                height: 88,
                child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                    ? Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (c, e, st) => Container(
                          color: Colors.grey[200],
                          child: const Icon(Icons.broken_image, size: 40),
                        ),
                      )
                    : Container(
                        color: Colors.grey[200],
                        child: const Center(child: Icon(Icons.image, size: 40)),
                      ),
              ),
            ),

            const SizedBox(width: 12),

            // details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // title + small badge if needed
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rs. ${item.price.toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Subtotal: Rs. ${item.totalPrice.toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),

            // qty + actions
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // minus
                    GestureDetector(
                      onTap: () {
                        if (item.quantity > 1) {
                          updateQuantity(item, item.quantity - 1);
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: const Icon(Icons.remove, size: 18),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        '${item.quantity}',
                        style: GoogleFonts.poppins(),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // plus
                    GestureDetector(
                      onTap: () => updateQuantity(item, item.quantity + 1),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.brown.shade700,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.all(6),
                        child: const Icon(
                          Icons.add,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // delete
                IconButton(
                  onPressed: () => removeItem(item),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep color scheme consistent with your app (you used brown shades before).
    final primary = Colors.brown.shade700;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My Cart',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: primary,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : (cartItems.isEmpty
                ? _emptyState()
                : Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.only(top: 12, bottom: 12),
                          itemCount: cartItems.length,
                          itemBuilder: (context, index) =>
                              _buildCartTile(cartItems[index]),
                        ),
                      ),

                      // bottom summary & checkout bar
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          border: Border(
                            top: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Total',
                                    style: GoogleFonts.poppins(
                                      color: Colors.grey[700],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Rs. ${totalAmount.toStringAsFixed(2)}',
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
                              width:
                                  170, // fixed width prevents infinite-width error
                              height: 48,
                              child: ElevatedButton(
                                onPressed: () async {
                                  //proceed to checkout button functionality
                                  if (cartItems.isEmpty) return;

                                  // open address list in checkout mode and get selected address back
                                  final selectedAddress = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AddressListScreen(
                                        isCheckout: true,
                                      ),
                                    ),
                                  );

                                  if (selectedAddress == null) {
                                    // user didn't pick an address
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Please select a shipping address.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }

                                  // go to payment screen
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => PaymentScreen(
                                        cartItems: cartItems,
                                        totalAmount: totalAmount,
                                        selectedAddress: selectedAddress,
                                      ),
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  'Proceed to Checkout',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )),
    );
  }
}
