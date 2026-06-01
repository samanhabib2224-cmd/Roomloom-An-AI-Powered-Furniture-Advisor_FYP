// ignore_for_file: use_build_context_synchronously

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/models/furniture.dart';
import 'package:roomloom/models/order.dart';
import 'package:roomloom/providers/profile_provider.dart';
import 'package:roomloom/screens/auth/signin_screen.dart';
import 'package:roomloom/screens/seller/seller_add_product_screen.dart';
import 'package:roomloom/screens/seller/seller_manage_products_screen.dart';
import 'package:roomloom/screens/seller/seller_orders_screen.dart';
import 'package:roomloom/screens/seller/seller_profile_screen.dart';
import 'package:roomloom/services/order_service.dart';
import 'package:roomloom/services/supabase_service.dart';
import 'package:roomloom/widgets/seller_notification_bell.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

extension StringCasingExtension on String {
  String capitalize() {
    if (isEmpty) return '';
    return this[0].toUpperCase() + substring(1);
  }
}

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  late SupabaseService supabaseService;
  late OrderService orderService;
  Timer? _refreshTimer;

  List<Furniture> allProducts = [];
  List<Order> recentOrders = [];
  Map<String, int> orderStatusCounts = {
    'pending': 0,
    'processing': 0,
    'delivered': 0,
    'shipped': 0,
    'out for delivery': 0,
    'cancelled': 0,
  };

  bool isLoading = true;
  double totalRevenue = 0.0;

  @override
  void initState() {
    super.initState();
    supabaseService = SupabaseService();
    orderService = OrderService(supabase: supabaseService.supabase);

    _fetchDashboardData();

    // 🔄 AUTO REFRESH (silent)
    _refreshTimer = Timer.periodic(const Duration(seconds: 20), (timer) {
      _fetchDashboardDataSilently();
    });
  }

  Future<void> _fetchDashboardData() async {
    setState(() => isLoading = true);
    final profile = Provider.of<ProfileProvider>(
      context,
      listen: false,
    ).profile;
    if (profile == null) {
      setState(() => isLoading = false);
      return;
    }
    try {
      final products = await supabaseService.fetchSellerProducts();
      final orders = await orderService.fetchSellerOrders(profile.id);

      // Dynamic status counts
      final Map<String, int> statusCounts = {};
      double revenue = 0.0;

      for (var order in orders) {
        final status = order.status.toLowerCase();
        statusCounts[status] = (statusCounts[status] ?? 0) + 1;
        for (var item in order.items) {
          revenue += item.price * item.quantity;
        }
      }

      setState(() {
        allProducts = products;
        recentOrders = orders.take(5).toList();
        orderStatusCounts = statusCounts;
        totalRevenue = revenue;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching dashboard data: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchDashboardDataSilently() async {
    try {
      final profile = Provider.of<ProfileProvider>(
        context,
        listen: false,
      ).profile;

      if (profile == null) return;

      final products = await supabaseService.fetchSellerProducts();
      final orders = await orderService.fetchSellerOrders(profile.id);

      final Map<String, int> statusCounts = {};
      double revenue = 0.0;

      for (var order in orders) {
        final status = order.status.toLowerCase();
        statusCounts[status] = (statusCounts[status] ?? 0) + 1;

        for (var item in order.items) {
          revenue += item.price * item.quantity;
        }
      }

      if (!mounted) return;

      setState(() {
        allProducts = products;
        recentOrders = orders.take(5).toList();
        orderStatusCounts = statusCounts;
        totalRevenue = revenue;
      });
    } catch (e) {
      debugPrint("Silent refresh error: $e");
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          "Logout Account",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF5D4037),
          ),
        ),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(fontSize: 16)),
          ),
          SizedBox(height: 10),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5D4037),
            ),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();

              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SignInScreen()),
                (route) => false,
              );
            },
            child: const Text("Logout Account"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = Provider.of<ProfileProvider>(context).profile;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1000;
    final isTablet = screenWidth > 650;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F1),
      appBar: AppBar(
        backgroundColor: const Color(0xFF5D4037),
        elevation: 0,
        title: const Text("Seller Dashboard"),
        actions: [
          /// Notification Bell
          const SellerNotificationBell(color: Colors.white),

          /// Profile Icon
          IconButton(
            icon: const Icon(Icons.co_present_outlined),
            tooltip: 'profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SellerProfileScreen()),
              );
            },
          ),

          /// Logout Button
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'logout account',
            onPressed: () {
              _showLogoutDialog();
            },
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _storeHeader(profile),
                  const SizedBox(height: 16),
                  _statsGrid(
                    isDesktop,
                    isTablet,
                    productsCount: allProducts.length,
                    ordersCount:
                        recentOrders.length +
                        orderStatusCounts.values.fold<int>(
                          0,
                          (sum, element) => sum + element,
                        ) -
                        recentOrders.length,
                    pendingCount: orderStatusCounts['pending'] ?? 0,
                    revenue: totalRevenue,
                  ),
                  const SizedBox(height: 16),
                  _orderStatusRow(isDesktop, statusCounts: orderStatusCounts),
                  const SizedBox(height: 16),
                  _inventoryAndActions(
                    isDesktop,
                    isTablet,
                    newProductsCount: allProducts
                        .where((p) => p.condition?.toLowerCase() == 'new')
                        .length,
                    oldProductsCount: allProducts
                        .where((p) => p.condition?.toLowerCase() == 'old')
                        .length,
                    outOfStockCount: allProducts
                        .where((p) => (p.stock <= 0))
                        .length,
                  ),
                  const SizedBox(height: 20),
                  _recentOrders(recentOrders),
                ],
              ),
            ),
    );
  }

  // ================= STORE HEADER =================
  Widget _storeHeader(profile) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: const Color(0xFF5D4037),
            backgroundImage: profile?.profileImage != null
                ? NetworkImage(profile!.profileImage!)
                : null,
            child: profile?.profileImage == null
                ? const Icon(Icons.store, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.name ?? "Seller Store",
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  profile != null && profile.role == 'seller'
                      ? "Verified Seller • Active Store"
                      : "Customer",
                  style: const TextStyle(fontSize: 12, color: Colors.green),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ================= STATS GRID =================
  Widget _statsGrid(
    bool isDesktop,
    bool isTablet, {
    required int productsCount,
    required int ordersCount,
    required int pendingCount,
    required double revenue,
  }) {
    final crossAxisCount = isDesktop
        ? 4
        : isTablet
        ? 2
        : 2;

    return GridView.count(
      crossAxisCount: crossAxisCount,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 3.2,
      children: [
        _MiniStat(
          icon: Icons.inventory,
          label: "Products",
          value: productsCount.toString(),
        ),
        _MiniStat(
          icon: Icons.shopping_cart,
          label: "Orders",
          value: ordersCount.toString(),
        ),
        _MiniStat(
          icon: Icons.pending_actions,
          label: "Pending",
          value: pendingCount.toString(),
        ),
        _MiniStat(
          icon: Icons.attach_money,
          label: "Revenue",
          value: "Rs ${revenue.toStringAsFixed(0)}",
        ),
      ],
    );
  }

  // ================= ORDER STATUS =================

  Widget _orderStatusRow(
    bool isDesktop, {
    required Map<String, int> statusCounts,
  }) {
    final statusList = statusCounts.entries.toList();

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: statusList.map((entry) {
        Color color;
        switch (entry.key) {
          case 'pending':
            color = Colors.orange;
            break;
          case 'processing':
            color = Colors.blue;
            break;
          case 'shipped':
            color = Colors.indigo;
            break;
          case 'out for delivery':
            color = Colors.amber;
            break;
          case 'delivered':
            color = Colors.green;
            break;
          case 'cancelled':
            color = Colors.red;
            break;
          default:
            color = Colors.grey;
        }

        return SizedBox(
          width: isDesktop ? 150 : 120,
          child: _statusCard(
            entry.key.capitalize(),
            entry.value.toString(),
            color,
          ),
        );
      }).toList(),
    );
  }

  // ================= INVENTORY + QUICK ACTIONS =================
  Widget _inventoryAndActions(
    bool isDesktop,
    bool isTablet, {
    required int newProductsCount,
    required int oldProductsCount,
    required int outOfStockCount,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// INVENTORY SUMMARY
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Inventory Summary",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _InventoryRow("New Products", newProductsCount.toString()),
                    _InventoryRow("Old Products", oldProductsCount.toString()),
                    _InventoryRow("Out of Stock", outOfStockCount.toString()),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),

            /// QUICK ACTIONS
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: _cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Quick Actions",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: isDesktop
                          ? 2
                          : isTablet
                          ? 2
                          : 1,
                      shrinkWrap: true,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 3.2,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _ActionCard(
                          title: "Add Product",
                          icon: Icons.add_box,
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SellerAddProductScreen(),
                              ),
                            );

                            if (result == true) {
                              _fetchDashboardData();
                            }
                          },
                        ),

                        _ActionCard(
                          title: "Manage Products",
                          icon: Icons.list_alt,
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    const SellerManageProductsScreen(),
                              ),
                            );

                            if (result == true) {
                              _fetchDashboardData(); // Refresh dashboard after adding
                            }
                          },
                        ),
                        _ActionCard(
                          title: "View Orders",
                          icon: Icons.receipt_long,
                          onTap: () async {
                            final result = await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const SellerOrdersScreen(),
                              ),
                            );

                            if (result == true) {
                              _fetchDashboardData(); // Refresh dashboard after adding
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ================= RECENT ORDERS =================
  Widget _recentOrders(List<Order> recentOrders) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Recent Orders",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ...recentOrders.map(
          (order) => _OrderTile(
            order.orderNumber,
            order.status,
            order.totalPrice.toStringAsFixed(0),
          ),
        ),
      ],
    );
  }

  // ================= HELPERS =================
  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
  );

  Widget _statusCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: color, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}

// ================= SMALL WIDGETS =================

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 5)],
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF5D4037)),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}

class _InventoryRow extends StatelessWidget {
  final String label;
  final String value;
  const _InventoryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback? onTap;

  const _ActionCard({required this.title, required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: const LinearGradient(
            colors: [Color(0xFF5D4037), Color(0xFF8D6E63)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final String id;
  final String status;
  final String amount;

  const _OrderTile(this.id, this.status, this.amount);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        title: Text("Order #$id"),
        subtitle: Text(status),
        trailing: Text(
          "Rs $amount",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
