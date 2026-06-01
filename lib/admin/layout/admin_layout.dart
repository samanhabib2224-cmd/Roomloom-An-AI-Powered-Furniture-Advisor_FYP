import 'dart:async';
import 'package:flutter/material.dart';
import 'package:roomloom/admin/screens/admin_customers_screen.dart';
import 'package:roomloom/admin/screens/admin_orders_screen.dart';
import 'package:roomloom/admin/screens/admin_profile_screen.dart';
import 'package:roomloom/admin/screens/admin_sellers_screen.dart';
import 'package:roomloom/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../admin_theme.dart';
import '../screens/dashboard_screen.dart';
import '../screens/products_screen.dart';

class AdminLayout extends StatefulWidget {
  const AdminLayout({super.key});

  @override
  State<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends State<AdminLayout> {
  int _selectedIndex = 0;
  OverlayEntry? _welcomeOverlay;
  // ✅ ADD THIS
  String _lastSearchQuery = '';

  final List<String> _titles = [
    "Dashboard",
    "Products",
    "Orders",
    "Sellers",
    "Customers",
  ];

  @override
  void initState() {
    super.initState();
    // show welcome overlay once after first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showWelcomeOverlay();
    });
  }

  void _showWelcomeOverlay() {
    if (_welcomeOverlay != null) return;

    final overlay = OverlayEntry(
      builder: (ctx) {
        return Positioned.fill(
          child: IgnorePointer(
            child: Material(
              color: Colors.transparent,
              child: Center(
                child: AnimatedOpacity(
                  opacity: 1.0,
                  duration: const Duration(milliseconds: 300),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: AdminTheme.primary.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black26,
                          blurRadius: 12,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Text(
                      "Welcome, Admin!",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    _welcomeOverlay = overlay;
    Overlay.of(context).insert(overlay);

    Future.delayed(const Duration(milliseconds: 2200), () {
      _welcomeOverlay?.remove();
      _welcomeOverlay = null;
    });
  }

  IconData _getIcon(int index) {
    switch (index) {
      case 0:
        return Icons.dashboard;
      case 1:
        return Icons.chair;
      case 2:
        return Icons.receipt_long;
      case 3:
        return Icons.store;
      case 4:
        return Icons.person;
      default:
        return Icons.dashboard;
    }
  }

  Future<void> _logout(BuildContext context) async {
    await Supabase.instance.client.auth.signOut();
    await Future.delayed(const Duration(milliseconds: 50));
    if (!context.mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
  }

  // Drawer for small screens
  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      elevation: 18,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFFFF), Color(0xFFF3F8FF)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              offset: Offset(6, 0),
              blurRadius: 18,
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                height: 92,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                alignment: Alignment.centerLeft,
                child: Row(
                  children: const [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AdminTheme.primary,
                      child: Icon(Icons.home, color: Colors.white),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        ' Admin',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: _titles.length,
                  itemBuilder: (ctx, i) {
                    final selected = _selectedIndex == i;
                    return Material(
                      color: selected
                          ? AdminTheme.primaryLight.withOpacity(0.12)
                          : Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          setState(() => _selectedIndex = i);
                          Navigator.of(context).maybePop();
                        },
                        child: Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              Icon(
                                _getIcon(i),
                                color: selected
                                    ? AdminTheme.primary
                                    : Colors.black54,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _titles[i],
                                  style: TextStyle(
                                    color: selected
                                        ? AdminTheme.primary
                                        : Colors.black87,
                                  ),
                                ),
                              ),
                              if (selected)
                                Container(
                                  width: 8,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: AdminTheme.primary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).maybePop();
                      _logout(context);
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      child: const Row(
                        children: [
                          Icon(Icons.logout),
                          SizedBox(width: 12),
                          Text('Logout'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Permanent sidebar (wide screens)
  Widget _buildPermanentSidebar(bool expanded) {
    return Container(
      width: expanded ? 220 : 80,
      decoration: BoxDecoration(
        gradient: expanded
            ? const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFF7FBFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            offset: Offset(6, 0),
            blurRadius: 12,
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            if (expanded)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: const [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AdminTheme.primary,
                      child: Icon(Icons.home, color: Colors.white),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Admin',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: AdminTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: _titles.length,
                itemBuilder: (ctx, i) {
                  final selected = _selectedIndex == i;
                  return expanded
                      ? Material(
                          color: selected
                              ? AdminTheme.primaryLight.withOpacity(0.12)
                              : Colors.transparent,
                          child: InkWell(
                            onTap: () => setState(() => _selectedIndex = i),
                            child: Container(
                              height: 56,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _getIcon(i),
                                    color: selected
                                        ? AdminTheme.primary
                                        : Colors.black54,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _titles[i],
                                      style: TextStyle(
                                        color: selected
                                            ? AdminTheme.primary
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                  if (selected)
                                    Container(
                                      width: 8,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: AdminTheme.primary,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : Tooltip(
                          message: _titles[i],
                          child: InkWell(
                            onTap: () => setState(() => _selectedIndex = i),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              height: 56,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AdminTheme.primary.withOpacity(0.08)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      _getIcon(i),
                                      color: selected
                                          ? AdminTheme.primary
                                          : Colors.black54,
                                      size: 20,
                                    ),
                                  ),
                                  if (selected)
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      width: 6,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: AdminTheme.primary,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: expanded
                  ? Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _logout(context),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.centerLeft,
                          child: const Row(
                            children: [
                              Icon(Icons.logout),
                              SizedBox(width: 12),
                              Expanded(child: Text('Logout')),
                            ],
                          ),
                        ),
                      ),
                    )
                  : Tooltip(
                      message: 'Logout',
                      child: InkWell(
                        onTap: () => _logout(context),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          child: const Icon(Icons.logout),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _openSearchDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController();
        List<Map<String, dynamic>> searchResults = [];
        bool isLoading = false;
        String? error;
        Timer? debounce;

        // run search (called after debounce)
        Future<void> performSearch(
          String query,
          StateSetter setStateInner,
        ) async {
          if (query.trim().isEmpty) {
            setStateInner(() {
              searchResults = [];
              error = null;
              isLoading = false;
            });
            return;
          }

          setStateInner(() {
            isLoading = true;
            error = null;
          });

          try {
            final service = AdminSupabaseService();
            final futures = await Future.wait([
              service.searchOrders(search: query),
              service.searchProducts(search: query),
              service.searchCustomers(search: query),
            ]);

            final orders = futures[0];
            final products = futures[1];
            final customers = futures[2];

            final combined = <Map<String, dynamic>>[
              ...orders.map((o) => {'type': 'Order', 'data': o}),
              ...products.map((p) => {'type': 'Product', 'data': p}),
              ...customers.map((c) => {'type': 'Customer', 'data': c}),
            ];

            setStateInner(() {
              searchResults = combined;
              isLoading = false;
            });
          } catch (e, st) {
            debugPrint('Search error: $e\n$st');
            setStateInner(() {
              error = 'Search failed';
              isLoading = false;
              searchResults = [];
            });
          }
        }

        return StatefulBuilder(
          builder: (context, setStateInner) {
            return AlertDialog(
              title: const Text('Search'),
              content: SizedBox(
                width: 400,
                height: 150,
                child: Column(
                  children: [
                    TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        hintText: 'Search orders, products, customers...',
                        suffixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) {
                        _lastSearchQuery = v; // ✅ ADD THIS
                        debounce?.cancel();
                        debounce = Timer(const Duration(milliseconds: 300), () {
                          performSearch(v, setStateInner);
                        });
                      },
                      onSubmitted: (v) {
                        _lastSearchQuery = v; // ✅ ADD THIS
                        debounce?.cancel();
                        performSearch(v, setStateInner);
                      },
                    ),
                    const SizedBox(height: 12),
                    if (isLoading) const CircularProgressIndicator(),
                    if (!isLoading && (error != null))
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    if (!isLoading &&
                        searchResults.isEmpty &&
                        (controller.text.trim().isNotEmpty) &&
                        error == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Text(
                          'No results',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    if (!isLoading && searchResults.isNotEmpty)
                      Expanded(
                        child: ListView.builder(
                          itemCount: searchResults.length,
                          itemBuilder: (ctx, idx) {
                            final item = searchResults[idx];
                            final type = (item['type'] ?? 'Item') as String;
                            final data = item['data'] as Map<String, dynamic>;
                            final title =
                                (data['name'] ??
                                        data['order_number'] ??
                                        data['email'] ??
                                        'No name')
                                    .toString();

                            return ListTile(
                              leading: Icon(
                                type == 'Order'
                                    ? Icons.receipt
                                    : type == 'Product'
                                    ? Icons.chair
                                    : Icons.person,
                              ),
                              title: Text(title),
                              subtitle: Text(type),
                              onTap: () {
                                // cancel debounce, close dialog and switch tab
                                debounce?.cancel();
                                Navigator.of(ctx).pop();
                                setState(() {
                                  if (type == 'Order') {
                                    _selectedIndex = 2;
                                  } else if (type == 'Product') {
                                    _selectedIndex = 1;
                                  } else {
                                    _selectedIndex = 4;
                                  }
                                });
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    debounce?.cancel();
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 900;

        return Scaffold(
          drawer: isWide ? null : _buildDrawer(context),
          body: Row(
            children: [
              if (isWide) _buildPermanentSidebar(true),
              Expanded(
                child: Column(
                  children: [
                    // Topbar
                    Container(
                      height: 64,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                        color: AdminTheme.panel,
                        border: Border(
                          bottom: BorderSide(color: AdminTheme.border),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (!isWide)
                            Builder(
                              builder: (ctx) {
                                return IconButton(
                                  icon: const Icon(Icons.menu),
                                  onPressed: () =>
                                      Scaffold.of(ctx).openDrawer(),
                                  tooltip: 'Open menu',
                                );
                              },
                            ),
                          Text(
                            _titles[_selectedIndex],
                            style: AdminTheme.theme().textTheme.titleLarge,
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: _openSearchDialog,
                            tooltip: 'Search',
                          ),
                          const SizedBox(width: 8),
                          const Spacer(),
                          PopupMenuButton<int>(
                            tooltip: 'Account',
                            itemBuilder: (ctx) => const [
                              PopupMenuItem(value: 0, child: Text('Profile')),
                              PopupMenuItem(value: 1, child: Text('Logout')),
                            ],
                            onSelected: (v) {
                              if (v == 1) _logout(context);
                              if (v == 0) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AdminProfileScreen(),
                                  ),
                                );
                              }
                            },
                            child: CircleAvatar(
                              backgroundColor: AdminTheme.primary,
                              child: const Icon(
                                Icons.admin_panel_settings,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: _selectedIndex == 0
                          ? SingleChildScrollView(
                              padding: const EdgeInsets.all(18),
                              child: DashboardScreen(
                                searchQuery: _lastSearchQuery,
                              ),
                            )
                          : _selectedIndex == 1
                          ? ProductsScreen()
                          : _selectedIndex == 2
                          ? AdminOrdersScreen()
                          : _selectedIndex == 4
                          ? AdminCustomersScreen()
                          : const AdminSellersScreen(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
