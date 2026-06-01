// lib/screens/checkout/order_review_screen.dart
// ignore_for_file: avoid_print, duplicate_ignore

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roomloom/screens/checkout/payment_gateway_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:roomloom/models/cart_item.dart';
import 'package:roomloom/models/address.dart';
import 'package:roomloom/services/cart_service.dart';
import 'order_success_screen.dart';

class OrderReviewScreen extends StatefulWidget {
  final List<CartItem> cartItems;
  final double totalAmount;
  final Address selectedAddress;
  final String paymentMethod; // 'COD' or 'ONLINE_PLACEHOLDER'

  const OrderReviewScreen({
    super.key,
    required this.cartItems,
    required this.totalAmount,
    required this.selectedAddress,
    required this.paymentMethod,
  });

  @override
  State<OrderReviewScreen> createState() => _OrderReviewScreenState();
}

class _OrderReviewScreenState extends State<OrderReviewScreen>
    with SingleTickerProviderStateMixin {
  late final SupabaseClient supabase;
  late final CartService cartService;

  bool _isPlacing = false;
  String? _error;
  double _progress = 0.0;

  // profile
  Map<String, dynamic>? _profile;
  bool _loadingProfile = true;

  @override
  void initState() {
    super.initState();
    supabase = Supabase.instance.client;
    cartService = CartService(supabase: supabase);
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      setState(() {
        _profile = null;
        _loadingProfile = false;
      });
      return;
    }

    try {
      final res = await supabase
          .from('profiles')
          .select('id, name, email, profile_image, phone')
          .eq('id', uid)
          .maybeSingle();
      if (!mounted) return;
      if (res != null) {
        setState(() {
          _profile = Map<String, dynamic>.from(res as Map);
          _loadingProfile = false;
        });
      } else {
        final u = supabase.auth.currentUser;
        setState(() {
          _profile = {
            'id': u?.id,
            'name':
                u?.userMetadata?['name'] ??
                (u?.email?.split('@').first ?? 'Unnamed'),
            'email': u?.email,
            'profile_image': null,
            'phone': null,
          };
          _loadingProfile = false;
        });
      }
    } catch (_) {
      final u = supabase.auth.currentUser;
      if (!mounted) return;
      setState(() {
        _profile = {
          'id': u?.id,
          'name':
              u?.userMetadata?['name'] ??
              (u?.email?.split('@').first ?? 'Unnamed'),
          'email': u?.email,
          'profile_image': null,
          'phone': null,
        };
        _loadingProfile = false;
      });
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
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
          step('Review', true),
        ],
      ),
    );
  }

  Future<void> _placeOrder() async {
    setState(() {
      _isPlacing = true;
      _error = null;
      _progress = 0.05;
    });

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      setState(() {
        _isPlacing = false;
        _error = 'User not logged in.';
      });
      return;
    }

    final isPlaceholderOnline = widget.paymentMethod == 'ONLINE_PLACEHOLDER';
    var transactionStatus = 'pending';

    try {
      setState(() => _progress = 0.12);

      // ==============================
      // 🔵 1. STOCK CHECK
      // ==============================
      for (final item in widget.cartItems) {
        final product = await supabase
            .from('furniture')
            .select('stock')
            .eq('id', item.furnitureId)
            .single();

        if (product['stock'] < item.quantity) {
          setState(() {
            _isPlacing = false;
            _error =
                '${item.name} has only ${product['stock']} left, but you want ${item.quantity}';
            _progress = 0.0;
          });
          return;
        }
      }
      //====================================
      if (isPlaceholderOnline) {
        await Future.delayed(const Duration(milliseconds: 600));
        setState(() => _progress = 0.32);
        await Future.delayed(const Duration(milliseconds: 600));
        // transactionStatus = 'success';
        transactionStatus = 'pending';
        setState(() => _progress = 0.55);
      } else {
        transactionStatus = 'pending';
        setState(() => _progress = 0.3);
      }

      // insert order
      final orderResp = await supabase
          .from('orders')
          .insert({
            'user_id': userId,
            'total_price': widget.totalAmount,
            'payment_method': widget.paymentMethod == 'ONLINE_PLACEHOLDER'
                ? 'ONLINE'
                : widget.paymentMethod,
            'transaction_status': transactionStatus,
            'shipping_address_id': widget.selectedAddress.id,
          })
          .select()
          .single();

      setState(() => _progress = 0.75);

      final orderId = orderResp['id'] as int;

      // insert order_items
      final itemsToInsert = widget.cartItems
          .map(
            (c) => {
              'order_id': orderId,
              'furniture_id': c.furnitureId,
              'quantity': c.quantity,
              'price': c.price,
            },
          )
          .toList();

      await supabase.from('order_items').insert(itemsToInsert);
      setState(() => _progress = 0.9);

      // 🔵 4. STOCK DEDUCTION (RPC)
      // ==============================
      for (final item in widget.cartItems) {
        try {
          print('RPC CALL → ID: ${item.furnitureId}, QTY: ${item.quantity}');

          await supabase.rpc(
            'decrease_stock',
            params: {'furniture_id': item.furnitureId, 'qty': item.quantity},
          );
        } catch (e) {
          setState(() {
            _isPlacing = false;
            _error = 'Stock update failed: $e';
            _progress = 0.0;
          });
          return;
        }
      }

      setState(() => _progress = 0.9);

      // 1️⃣ Get all order_items for this order
      final items =
          (await supabase
                  .from('order_items')
                  .select(
                    'id, seller_id, furniture_id, quantity, price, furniture(name)',
                  )
                  .eq('order_id', orderId))
              as List<dynamic>;

      // 2️⃣ Get the order number for human-friendly notification
      final orderData = await supabase
          .from('orders')
          .select('order_number')
          .eq('id', orderId)
          .single();

      final orderNumber = orderData['order_number'];

      // 3️⃣ Group items by seller
      final Map<String, List<Map<String, dynamic>>> sellerItems = {};
      for (var item in items) {
        final sellerId = item['seller_id'];
        if (sellerId == null) continue;

        if (!sellerItems.containsKey(sellerId)) {
          sellerItems[sellerId] = [];
        }
        sellerItems[sellerId]!.add(item);
      }

      // 4️⃣ Send notification to each seller with their items
      for (var entry in sellerItems.entries) {
        final sellerId = entry.key;
        final itemsList = entry.value;

        final itemDetails = itemsList
            .map((i) => "${i['furniture']['name']} x${i['quantity']}")
            .join(", ");

        await supabase.from('notifications').insert({
          'user_id': sellerId,
          'title': 'New Order 🛒',
          'message':
              'You received order #$orderNumber with items: $itemDetails',
        });
      }
      // notification for customer
      await supabase
          .from('notifications')
          .insert({
            'user_id': userId,
            'title': 'Order Placed',
            'message': 'Your order #$orderNumber was placed successfully.',
          })
          .catchError((_) {});

      // clear cart
      for (final ci in widget.cartItems) {
        try {
          await cartService.removeFromCart(ci.id);
        } catch (_) {}
      }

      setState(() => _progress = 1.0);

      if (!mounted) return;

      if (widget.paymentMethod == 'ONLINE_PLACEHOLDER') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => PaymentGatewayScreen(orderId: orderId),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => OrderSuccessScreen(orderId: orderId),
          ),
        );
      }
    } catch (e, st) {
      // ignore: avoid_print
      print('Place order error: $e\n$st');
      setState(() {
        _isPlacing = false;
        _error = 'Failed to place order. Please try again.';
        _progress = 0.0;
      });
    }
  }

  Widget _combinedDetailsCard() {
    final a = widget.selectedAddress;
    final name = _profile?['name'] ?? 'Customer';
    final email = _profile?['email'] ?? supabase.auth.currentUser?.email ?? '';
    final phone = _profile?['phone'] ?? a.phone ?? '';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Customer & Shipping',
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),

            // Name
            Text(
              'Name',
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Text(
              name,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 12),
            // Email
            Text(
              'Email',
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Text(email, style: GoogleFonts.poppins(fontSize: 14)),

            const SizedBox(height: 12),
            // Phone
            Text(
              'Phone',
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Text(phone, style: GoogleFonts.poppins(fontSize: 14)),

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            // Address label
            Text(
              'Address Label',
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Text(
              a.label,
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 10),
            // Line 1
            Text(
              'Address Line 1',
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 6),
            Text(a.line1, style: GoogleFonts.poppins(fontSize: 14)),

            if (a.line2 != null && a.line2!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Address Line 2',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 6),
              Text(a.line2!, style: GoogleFonts.poppins(fontSize: 14)),
            ],

            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'City',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(a.city, style: GoogleFonts.poppins(fontSize: 14)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Postal Code',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.postalCode ?? '-',
                        style: GoogleFonts.poppins(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemTile(CartItem item) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 70,
            height: 70,
            child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                ? Image.network(
                    item.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image),
                    ),
                  )
                : Container(
                    color: Colors.grey[200],
                    child: const Icon(Icons.image),
                  ),
          ),
        ),
        title: Text(
          item.name,
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Text(
              'Qty: ${item.quantity}',
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              'Price: Rs. ${item.price.toStringAsFixed(2)}',
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[800]),
            ),
          ],
        ),
        trailing: Text(
          'Rs. ${item.totalPrice.toStringAsFixed(2)}',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Colors.brown.shade700;

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: Text(
              'Review Order',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            backgroundColor: primary,
          ),
          body: Column(
            children: [
              const SizedBox(height: 10),
              _buildStepper(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  children: [
                    if (_loadingProfile)
                      const SizedBox(
                        height: 80,
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else
                      _combinedDetailsCard(),

                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Items',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...widget.cartItems.map(_buildItemTile),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'Payment',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.brown.shade100,
                            child: Icon(
                              Icons.payment,
                              color: Colors.brown.shade700,
                            ),
                          ),
                          title: Text(
                            'Payment Method',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            widget.paymentMethod == 'ONLINE_PLACEHOLDER'
                                ? 'Online (Demo)'
                                : widget.paymentMethod,
                            style: GoogleFonts.poppins(),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 90),
                  ],
                ),
              ),
            ],
          ),

          bottomNavigationBar: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null) ...[
                  Text(_error!, style: TextStyle(color: Colors.red.shade700)),
                  const SizedBox(height: 8),
                ],
                Row(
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
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isPlacing ? null : _placeOrder,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _isPlacing
                              ? Row(
                                  key: const ValueKey('placing'),
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: const [
                                    SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Text('Processing'),
                                  ],
                                )
                              : Text(
                                  'Place Order',
                                  key: const ValueKey('idle'),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Processing overlay
        if (_isPlacing)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_isPlacing,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _isPlacing ? 0.9 : 0.0,
                child: Container(
                  color: Colors.black.withOpacity(0.45),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 56,
                              height: 56,
                              child: CircularProgressIndicator(
                                value: _progress == 0 ? null : _progress,
                                strokeWidth: 4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              widget.paymentMethod == 'ONLINE_PLACEHOLDER'
                                  ? 'Processing payment (demo)...'
                                  : 'Placing your order...',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Please wait while we process your order.',
                              style: GoogleFonts.poppins(
                                color: Colors.grey[700],
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
