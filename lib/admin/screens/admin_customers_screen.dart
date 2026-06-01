import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/admin/providers/admin_customer_details_provider.dart';
import '../providers/admin_customer_provider.dart';
import '../admin_theme.dart';
import 'customer_details_screen.dart';

class AdminCustomersScreen extends StatefulWidget {
  final DateTimeRange? dateRange;
  const AdminCustomersScreen({super.key, this.dateRange});

  @override
  State<AdminCustomersScreen> createState() => _AdminCustomersScreenState();
}

class _AdminCustomersScreenState extends State<AdminCustomersScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = Provider.of<AdminCustomerProvider>(
        context,
        listen: false,
      );
      await provider.markSuspicious();
      if (!mounted) return;
      await provider.fetchCustomers();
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
            _buildHeader(),
            const SizedBox(height: 20),
            Expanded(child: _buildTable()),
          ],
        ),
      ),
    );
  }

  /// ---------------- HEADER ----------------
  Widget _buildHeader() => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: AdminTheme.gradientHeader,
    child: Center(
      child: Text(
        'Customers Control Panel',
        style: AdminTheme.heading.copyWith(color: Colors.white),
      ),
    ),
  );

  /// ---------------- TABLE ----------------
  Widget _buildTable() {
    return Consumer<AdminCustomerProvider>(
      builder: (context, provider, _) {
        if (provider.loading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.customers.isEmpty) {
          return const Center(child: Text('No customers found'));
        }

        return SingleChildScrollView(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tableHeader(),
                ...provider.customers.map((c) => _tableRow(c, provider)),
              ],
            ),
          ),
        );
      },
    );
  }

  /// ---------------- TABLE HEADER ----------------
  Widget _tableHeader() => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    decoration: AdminTheme.tableHeaderDecoration,
    child: const Row(
      children: [
        _HeaderCell('Name', 180),
        _HeaderCell('Orders', 90),
        _HeaderCell('Cancelled', 100),
        _HeaderCell('Suspicious', 110),
        _HeaderCell('Blocked', 90),
        _HeaderCell('Actions', 140),
      ],
    ),
  );

  /// ---------------- TABLE ROW ----------------
  Widget _tableRow(Map<String, dynamic> c, AdminCustomerProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: AdminTheme.tableRowDecoration,
      child: Row(
        children: [
          _Cell(c['name'] ?? '-', 180),
          _Cell('${c['total_orders'] ?? 0}', 90),
          _Cell('${c['cancelled_orders'] ?? 0}', 100),
          _StatusCell(c['suspicious'] == true),
          _StatusCell(c['is_blocked'] == true),
          _ActionsCell(c, provider),
        ],
      ),
    );
  }
}

/// ===================== CELLS =====================

class _HeaderCell extends StatelessWidget {
  final String text;
  final double width;
  const _HeaderCell(this.text, this.width);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Center(child: Text(text, style: AdminTheme.tableHeader)),
    );
  }
}

class _Cell extends StatelessWidget {
  final String text;
  final double width;
  const _Cell(this.text, this.width);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Center(child: Text(text, style: AdminTheme.tableCell)),
    );
  }
}

class _StatusCell extends StatelessWidget {
  final bool value;
  const _StatusCell(this.value);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: value
                ? AdminTheme.danger.withOpacity(0.15)
                : AdminTheme.success.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            value ? 'YES' : 'NO',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: value ? AdminTheme.danger : AdminTheme.success,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionsCell extends StatelessWidget {
  final Map<String, dynamic> c;
  final AdminCustomerProvider provider;
  const _ActionsCell(this.c, this.provider);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // INFO (Navigate to Customer Details Screen)
          IconButton(
            tooltip: 'Customer details',
            icon: const Icon(Icons.info_outline, color: Colors.blue),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChangeNotifierProvider(
                    create: (_) =>
                        AdminCustomerDetailsProvider()..fetchCustomer(c['id']),
                    child: AdminCustomerDetailsScreen(customerId: c['id']),
                  ),
                ),
              );
            },
          ),

          /// BLOCK / UNBLOCK
          IconButton(
            tooltip: c['is_blocked'] ? 'Unblock' : 'Block',
            icon: Icon(
              c['is_blocked'] ? Icons.lock_open : Icons.block,
              color: Colors.orange,
            ),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: Text(
                    c['is_blocked'] ? 'Unblock Customer?' : 'Block Customer?',
                  ),
                  content: Text(
                    'Are you sure you want to ${c['is_blocked'] ? 'unblock' : 'block'} this customer?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Confirm'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await provider.toggleBlock(c['id'], c['is_blocked'] ?? false);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Customer ${c['is_blocked'] ? 'unblocked' : 'blocked'} successfully',
                      ),
                    ),
                  );
                }
              }
            },
          ),

          /// DELETE
          IconButton(
            tooltip: 'Delete customer',
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Delete Customer?'),
                  content: const Text(
                    'This action cannot be undone. Are you sure?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await provider.deleteCustomer(c['id']);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Customer deleted successfully'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
