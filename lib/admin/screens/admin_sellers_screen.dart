// lib/admin/screens/admin_sellers_screen.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../admin_theme.dart';
import 'admin_seller_detail_screen.dart';

class AdminSellersScreen extends StatefulWidget {
  const AdminSellersScreen({super.key});

  @override
  State<AdminSellersScreen> createState() => _AdminSellersScreenState();
}

class _AdminSellersScreenState extends State<AdminSellersScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  List<Map<String, dynamic>> pendingSellers = [];
  List<Map<String, dynamic>> verifiedSellers = [];
  bool isLoading = true;
  bool showPending = true;

  @override
  void initState() {
    super.initState();
    fetchSellers();
  }

  Future<void> fetchSellers() async {
    setState(() => isLoading = true);
    try {
      final pendingRes = await supabase.from('admin_pending_sellers').select();
      final verifiedRes = await supabase
          .from('admin_verified_sellers')
          .select();

      setState(() {
        pendingSellers = List<Map<String, dynamic>>.from(pendingRes);
        verifiedSellers = List<Map<String, dynamic>>.from(verifiedRes);
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching sellers: $e');
      setState(() {
        pendingSellers = [];
        verifiedSellers = [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sellers = showPending ? pendingSellers : verifiedSellers;

    return Scaffold(
      backgroundColor: AdminTheme.background,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            _header(),
            const SizedBox(height: 12),
            _statusSwitch(),
            const SizedBox(height: 20),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _sellersTable(sellers),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AdminTheme.gradientHeader,
      child: Center(
        child: Text(
          'Sellers Management Panel',
          style: AdminTheme.heading.copyWith(
            color: Colors.white,
            shadows: [
              Shadow(blurRadius: 14, color: Colors.white.withOpacity(0.5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusSwitch() {
    return Row(
      children: [
        ChoiceChip(
          label: const Text('Pending'),
          selected: showPending,
          onSelected: (_) => setState(() => showPending = true),
        ),
        const SizedBox(width: 12),
        ChoiceChip(
          label: const Text('Verified'),
          selected: !showPending,
          onSelected: (_) => setState(() => showPending = false),
        ),
      ],
    );
  }

  Widget _sellersTable(List<Map<String, dynamic>> sellers) {
    if (sellers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.storefront, size: 64, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'No sellers available',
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
            _SellersHeader(),
            ...sellers.map(
              (seller) => _SellersRow(seller: seller, onRefresh: fetchSellers),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellersHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AdminTheme.tableHeaderDecoration,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: const [
          _Cell('Name', 180, header: true),
          _Cell('Email', 200, header: true),
          _Cell('Phone', 140, header: true),
          _Cell('Store', 180, header: true),
          _Cell('City', 120, header: true),
          _Cell('Status', 120, header: true),
          _Cell('Action', 120, header: true),
        ],
      ),
    );
  }
}

class _SellersRow extends StatelessWidget {
  final Map<String, dynamic> seller;
  final VoidCallback onRefresh;

  const _SellersRow({required this.seller, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    final status = seller['seller_status'] ?? 'pending';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: AdminTheme.tableRowDecoration,
      child: Row(
        children: [
          _Cell(seller['name'] ?? '-', 180),
          _Cell(seller['email'] ?? '-', 200),
          _Cell(seller['phone'] ?? '-', 140),
          _Cell(seller['store_name'] ?? '-', 180),
          _Cell(seller['city'] ?? '-', 120),
          _Cell(status, 120),
          SizedBox(
            width: 120,
            child: IconButton(
              icon: const Icon(Icons.visibility),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AdminSellerDetailScreen(sellerId: seller['id']),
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
