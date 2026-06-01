import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../admin_theme.dart';
import '../services/admin_order_service.dart';
import '../widgets/order_status_chip.dart';
import '../../models/order.dart';
import 'admin_order_details_screen.dart';

class AdminOrdersScreen extends StatefulWidget {
  final DateTimeRange? dateRange;
  const AdminOrdersScreen({super.key, this.dateRange});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  late AdminOrderService service;
  bool loading = true;
  List<Order> orders = [];
  List<Order> filteredOrders = [];

  final TextEditingController _searchController = TextEditingController();
  String selectedStatus = 'All';

  @override
  void initState() {
    super.initState();
    service = AdminOrderService(supabase: Supabase.instance.client);
    loadOrders();
  }

  Future<void> loadOrders() async {
    setState(() => loading = true);
    orders = await service.fetchAllOrders();
    filteredOrders = orders;
    setState(() => loading = false);
  }

  void applyFilters() {
    final query = _searchController.text.toLowerCase();

    setState(() {
      filteredOrders = orders.where((o) {
        final matchSearch =
            o.orderNumber.toLowerCase().contains(query) ||
            o.customerName.toLowerCase().contains(query);

        final matchStatus =
            selectedStatus == 'All' ||
            o.status.toLowerCase() == selectedStatus.toLowerCase();

        return matchSearch && matchStatus;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _header(),
            const SizedBox(height: 12),
            _statusLegend(),
            const SizedBox(height: 20),

            Row(
              children: [
                // Search field
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => applyFilters(),
                    decoration: const InputDecoration(
                      hintText: 'Search by order # or customer',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Status filter
                DropdownButton<String>(
                  value: selectedStatus,
                  items:
                      [
                            'All',
                            'Pending',
                            'Processing',
                            'Shipped',
                            'Out for delivery',
                            'Delivered',
                            'Cancelled',
                          ]
                          .map(
                            (s) => DropdownMenuItem(value: s, child: Text(s)),
                          )
                          .toList(),
                  onChanged: (v) {
                    selectedStatus = v!;
                    applyFilters();
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),

            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : _ordersTable(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.all(16),
    decoration: AdminTheme.gradientHeader,
    child: Center(
      child: Text(
        'Orders Management Panel',
        style: AdminTheme.heading.copyWith(
          color: Colors.white,
          shadows: [
            Shadow(blurRadius: 14, color: Colors.white.withOpacity(0.5)),
          ],
        ),
      ),
    ),
  );

  Widget _statusLegend() {
    final legend = {
      'Pending': Colors.orange,
      'Processing': Colors.blue,
      'Shipped': Colors.indigo,
      'Out for delivery': Colors.amber,
      'Delivered': Colors.green,
      'Cancelled': Colors.red,
    };

    return Wrap(
      spacing: 16,
      children: legend.entries.map((e) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(radius: 10, backgroundColor: e.value),
            const SizedBox(width: 8),
            Text(e.key, style: AdminTheme.label),
          ],
        );
      }).toList(),
    );
  }

  Widget _ordersTable() {
    if (filteredOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.receipt_long, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'No orders available',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _OrdersHeader(),
            ...filteredOrders.map(
              (o) => _OrdersRow(order: o, onRefresh: loadOrders),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AdminTheme.tableHeaderDecoration,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: const [
          _Cell('Order #', 160, header: true),
          _Cell('Date', 160, header: true),
          _Cell('Customer', 180, header: true),
          _Cell('Items', 80, header: true),
          _Cell('Total', 120, header: true),
          _Cell('Status', 140, header: true),
          _Cell('Action', 100, header: true),
        ],
      ),
    );
  }
}

class _OrdersRow extends StatelessWidget {
  final Order order;
  final VoidCallback onRefresh;

  const _OrdersRow({required this.order, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: AdminTheme.tableRowDecoration,
      child: Row(
        children: [
          _Cell(order.orderNumber, 160),
          _Cell(DateFormat.yMMMd().format(order.createdAt), 160),
          _Cell(order.customerName, 180),
          _Cell(order.totalItems.toString(), 80),
          _Cell('Rs ${order.totalPrice.toStringAsFixed(0)}', 120),
          SizedBox(
            width: 140,
            child: Center(child: OrderStatusChip(status: order.status)),
          ),
          SizedBox(
            width: 100,
            child: IconButton(
              icon: const Icon(Icons.visibility),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AdminOrderDetailsScreen(order: order),
                  ),
                );
                onRefresh();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final double width;
  final bool header;

  const _Cell(this.text, this.width, {this.header = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Center(
        child: Text(
          text,
          style: header ? AdminTheme.tableHeader : AdminTheme.tableCell,
        ),
      ),
    );
  }
}
