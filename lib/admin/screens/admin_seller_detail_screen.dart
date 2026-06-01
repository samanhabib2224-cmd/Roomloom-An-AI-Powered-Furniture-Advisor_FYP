// ignore_for_file: use_build_context_synchronously, avoid_web_libraries_in_flutter
import 'package:flutter/material.dart';
import 'package:roomloom/services/email_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../admin_theme.dart';

class AdminSellerDetailScreen extends StatefulWidget {
  final String sellerId;
  const AdminSellerDetailScreen({super.key, required this.sellerId});

  @override
  State<AdminSellerDetailScreen> createState() =>
      _AdminSellerDetailScreenState();
}

class _AdminSellerDetailScreenState extends State<AdminSellerDetailScreen> {
  final supabase = Supabase.instance.client;

  bool isLoading = true;
  Map<String, dynamic>? seller;
  double? latitude;
  double? longitude;

  /// signed URLs for private bucket
  final Map<String, String> _signedUrlCache = {};

  @override
  void initState() {
    super.initState();
    _loadSeller();
  }

  /// Load seller info + geocode + prepare signed urls
  Future<void> _loadSeller() async {
    try {
      final data = await supabase
          .from('seller_profiles')
          .select('*, profiles(*)')
          .eq('id', widget.sellerId)
          .maybeSingle();

      if (data != null) {
        seller = {...data, ...data['profiles']};

        latitude = seller!['latitude'];
        longitude = seller!['longitude'];

        // if (latitude == null || longitude == null) {
        //   await _geocodeAddress();
        // }

        await _prepareSignedUrls();
      }
    } catch (e) {
      debugPrint('Load seller error: $e');
    }

    setState(() => isLoading = false);
  }

  /// Prepare signed URLs for documents
  Future<void> _prepareSignedUrls() async {
    for (final key in [
      'store_photo',
      'cnic_front',
      'cnic_back',
      'trade_license',
    ]) {
      final fullUrl = seller![key];
      if (fullUrl == null) continue;

      final decoded = Uri.decodeFull(fullUrl);
      final uri = Uri.parse(decoded);

      final path = uri.path.split('/seller-documents/').last;

      final signedUrl = await supabase.storage
          .from('seller-documents')
          .createSignedUrl(path, 300);

      _signedUrlCache[key] = signedUrl;
    }
  }

  /// Document tile widget
  Widget _docTile(String title, String key) {
    final url = _signedUrlCache[key];
    if (url == null) return const Text('Not uploaded');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AdminTheme.label),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () {
            showDialog(
              context: context,
              builder: (_) =>
                  Dialog(child: InteractiveViewer(child: Image.network(url))),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              height: 120,
              width: 160,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmAction(String action) async {
    final isApprove = action == 'approve';

    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(isApprove ? 'Approve Seller' : 'Reject Seller'),
        content: Text(
          isApprove
              ? 'Are you sure you want to approve this seller?'
              : 'Are you sure you want to reject this seller?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isApprove ? Colors.green : AdminTheme.danger,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(isApprove ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );

    if (result == true) {
      await _updateStatus(isApprove ? 'verified' : 'rejected');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || seller == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final s = seller!;
    final status = s['seller_status'];
    final isBlocked = s['is_blocked'] ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Seller Details & Verification',
          style: AdminTheme.heading.copyWith(
            color: Colors.blue,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _section(
              'Seller Info',
              Column(
                children: [
                  _row('Name', s['name']),
                  _row('Email', s['email']),
                  _row('Phone', s['phone']),
                  _row('Status', status),
                ],
              ),
            ),
            _section(
              'Store Info',
              Column(
                children: [
                  _row('Store', s['store_name']),
                  _row('Address', s['store_address']),
                  _row('City', s['city']),
                ],
              ),
            ),
            _section(
              'Documents',
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _docTile('Store Photo', 'store_photo'),
                  _docTile('CNIC Front', 'cnic_front'),
                  _docTile('CNIC Back', 'cnic_back'),
                  _docTile('Trade License', 'trade_license'),
                ],
              ),
            ),
            //  _section('Store Location', _webMapIframe()),
            const SizedBox(height: 20),
            // Row(
            //   children: [
            //     Expanded(
            //       child: ElevatedButton(
            //         onPressed: status == 'pending'
            //             ? () => _updateStatus('verified')
            //             : null,
            //         child: const Text('Approve'),
            //       ),
            //     ),
            //     const SizedBox(width: 10),
            //     Expanded(
            //       child: ElevatedButton(
            //         onPressed: status == 'pending'
            //             ? () => _updateStatus('rejected')
            //             : null,
            //         style: ElevatedButton.styleFrom(
            //           backgroundColor: AdminTheme.danger,
            //         ),
            //         child: const Text('Reject'),
            //       ),
            //     ),
            //     const SizedBox(width: 10),
            //     Expanded(
            //       child: ElevatedButton(
            //         onPressed: () => _toggleBlock(!isBlocked),
            //         style: ElevatedButton.styleFrom(
            //           backgroundColor: isBlocked
            //               ? AdminTheme.success
            //               : AdminTheme.warning,
            //         ),
            //         child: Text(isBlocked ? 'Unblock' : 'Block'),
            //       ),
            //     ),
            //   ],
            // ),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 55,
                    child: ElevatedButton(
                      onPressed: status == 'pending'
                          ? () => _confirmAction('approve')
                          : null,
                      child: const Text(
                        'Approve',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 55,
                    child: ElevatedButton(
                      onPressed: status == 'pending'
                          ? () => _confirmAction('reject')
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AdminTheme.danger,
                      ),
                      child: const Text(
                        'Reject',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 55,
                    child: ElevatedButton(
                      onPressed: () => _toggleBlock(!isBlocked),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isBlocked
                            ? AdminTheme.success
                            : AdminTheme.warning,
                      ),
                      child: Text(
                        isBlocked ? 'Unblock' : 'Block',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateStatus(String status) async {
    final sellerEmail = seller!['email'];
    final sellerName = seller!['name'];
    final storeName = seller!['store_name'];

    // 1️⃣ Update seller status in database
    await supabase
        .from('profiles')
        .update({
          'seller_status': status,
          if (status == 'verified') 'role': 'seller',
        })
        .eq('id', widget.sellerId);

    // 2️⃣ Send email
    if (status == 'verified') {
      await sendEmail(
        toEmail: sellerEmail,
        subject: 'RoomLoom Seller Account Approved',
        message:
            '🎉 Great News!\n'
            'We’re happy to inform you that your seller account for "$storeName" has been successfully approved.'
            'You can now log in to your RoomLoom dashboard and start listing your products.'
            'If you need any help, feel free to contact our support team.\n\n'
            'Welcome to RoomLoom!\n',

        name: sellerName,
      );
    } else {
      await sendEmail(
        toEmail: sellerEmail,
        subject: 'RoomLoom Seller Account Rejected',
        message:
            'Thank you for applying a seller Account on RoomLoom.'
            'After reviewing your application for "$storeName", we regret to inform you that it has not been approved at this time. '
            'You may review your details and apply again, or contact our support team for further clarification.\n\n'
            'We appreciate your interest and hope to see you again.\n\n',

        name: sellerName,
      );
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  Future<void> _toggleBlock(bool block) async {
    await supabase
        .from('profiles')
        .update({'is_blocked': block})
        .eq('id', widget.sellerId);

    Navigator.pop(context, true);
  }

  Widget _section(String title, Widget content) => Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(16),
    decoration: AdminTheme.cardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AdminTheme.heading),
        const SizedBox(height: 12),
        content,
      ],
    ),
  );

  Widget _row(String label, String? value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(label, style: AdminTheme.label)),
        Expanded(child: Text(value ?? '-', style: AdminTheme.tableCell)),
      ],
    ),
  );
}
