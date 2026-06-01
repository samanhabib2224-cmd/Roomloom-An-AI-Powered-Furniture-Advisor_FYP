import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../admin_theme.dart';
import '../providers/admin_customer_details_provider.dart';

class AdminCustomerDetailsScreen extends StatefulWidget {
  final String customerId;
  const AdminCustomerDetailsScreen({super.key, required this.customerId});

  @override
  State<AdminCustomerDetailsScreen> createState() =>
      _AdminCustomerDetailsScreenState();
}

class _AdminCustomerDetailsScreenState
    extends State<AdminCustomerDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminCustomerDetailsProvider>().fetchCustomer(
        widget.customerId,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      body: Consumer<AdminCustomerDetailsProvider>(
        builder: (_, provider, __) {
          if (provider.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          final p = provider.profile!;
          return SingleChildScrollView(
            // 🔥 FIX OVERFLOW
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(p),
                const SizedBox(height: 24),
                _statsRow(p, provider.orders.length),
                const SizedBox(height: 32),
                _sectionTitle('Addresses'),
                _addressesTable(provider.addresses),
                const SizedBox(height: 32),
                _sectionTitle('Orders'),
                _ordersTable(provider.orders),
              ],
            ),
          );
        },
      ),
    );
  }

  // ================= HEADER =================
  Widget _header(Map<String, dynamic> p) => Container(
    padding: const EdgeInsets.all(18),
    decoration: AdminTheme.gradientHeader,
    child: Row(
      children: [
        const Icon(Icons.person, color: Colors.white, size: 36),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p['name'] ?? '-',
              style: AdminTheme.heading.copyWith(color: Colors.white),
            ),
            Text(
              p['email'] ?? '',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ],
    ),
  );

  // ================= STATS =================
  Widget _statsRow(Map<String, dynamic> p, int totalOrders) => Row(
    children: [
      _hoverStatCard(
        'Blocked',
        p['is_blocked'] == true ? 'YES' : 'NO',
        p['is_blocked'] == true ? Colors.red : Colors.green,
      ),
      _hoverStatCard(
        'Suspicious',
        p['suspicious'] == true ? 'YES' : 'NO',
        Colors.orange,
      ),
      _hoverStatCard('Total Orders', '$totalOrders', AdminTheme.primary),
    ],
  );

  Widget _hoverStatCard(String title, String value, Color color) => Expanded(
    child: _HoverWrapper(
      child: Container(
        margin: const EdgeInsets.only(right: 16),
        padding: const EdgeInsets.all(16),
        decoration: AdminTheme.cardDecoration,
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  // ================= ADDRESSES =================
  Widget _addressesTable(List<Map<String, dynamic>> list) {
    if (list.isEmpty) return const Text('No addresses found');

    return _tableWrapper(
      header: const Row(
        children: [
          _TH('Label', 100),
          _TH('Name', 160),
          _TH('Phone', 140),
          _TH('Address', 320),
          _TH('City', 120),
        ],
      ),
      rows: list.map((a) {
        return Row(
          children: [
            _TD(a['label'] ?? '-', 100),
            _TD(a['full_name'] ?? '-', 160),
            _TD(a['phone'] ?? '-', 140),
            _TD('${a['line1']} ${a['line2'] ?? ''}', 320),
            _TD(a['city'] ?? '-', 120),
          ],
        );
      }).toList(),
    );
  }

  // ================= ORDERS =================
  Widget _ordersTable(List<Map<String, dynamic>> list) {
    if (list.isEmpty) return const Text('No orders found');

    return _tableWrapper(
      header: const Row(
        children: [
          _TH('Order #', 160),
          _TH('Amount', 120),
          _TH('Status', 140),
          _TH('Date', 160),
        ],
      ),
      rows: list.map((o) {
        return Row(
          children: [
            _TD(o['order_number'] ?? '-', 160),
            _TD('Rs ${o['total_price']}', 120),
            _TD(o['status'] ?? '-', 140),
            _TD(o['created_at'].toString().substring(0, 10), 160),
          ],
        );
      }).toList(),
    );
  }

  // ================= HELPERS =================
  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      t,
      style: AdminTheme.heading.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AdminTheme.primary,
      ),
    ),
  );
  Widget _tableWrapper({required Widget header, required List<Widget> rows}) =>
      SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(12),
                decoration: AdminTheme.tableHeaderDecoration,
                child: header,
              ),

              // Rows
              ...rows.map(
                (r) => _HoverWrapper(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: AdminTheme.tableRowDecoration,
                    child: r,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

// ================= HOVER WRAPPER =================
class _HoverWrapper extends StatefulWidget {
  final Widget child;
  const _HoverWrapper({required this.child});

  @override
  State<_HoverWrapper> createState() => _HoverWrapperState();
}

class _HoverWrapperState extends State<_HoverWrapper> {
  bool hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => hover = true),
      onExit: (_) => setState(() => hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: hover
            ? (Matrix4.identity()..translate(0.0, -4.0))
            : Matrix4.identity(),
        child: widget.child,
      ),
    );
  }
}

// ================= TABLE CELLS =================
class _TH extends StatelessWidget {
  final String t;
  final double w;
  const _TH(this.t, this.w);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: w,
    child: Text(t, style: AdminTheme.tableHeader),
  );
}

class _TD extends StatelessWidget {
  final String t;
  final double w;
  const _TD(this.t, this.w);

  @override
  Widget build(BuildContext context) => SizedBox(
    width: w,
    child: Text(t, style: AdminTheme.tableCell),
  );
}
