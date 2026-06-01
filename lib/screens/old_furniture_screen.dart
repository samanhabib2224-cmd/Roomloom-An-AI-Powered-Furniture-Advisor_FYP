// ignore_for_file: use_build_context_synchronously, unused_field

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roomloom/screens/customer/customer_edit_old_furniture_screen.dart';
import 'package:roomloom/screens/product_detail_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/furniture_card.dart';
import '../services/cart_service.dart';
import '../models/cart_item.dart';

class OldFurnitureScreen extends StatefulWidget {
  const OldFurnitureScreen({super.key});

  @override
  State<OldFurnitureScreen> createState() => _OldFurnitureScreenState();
}

class _OldFurnitureScreenState extends State<OldFurnitureScreen> {
  final supabase = Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> _furnitureFuture;

  List<Map<String, dynamic>> _furnitureList = [];
  String _searchQuery = '';

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    _furnitureFuture = fetchFurniture(conditionFilter: 'Old');

    // 🔥 AUTO REFRESH (SILENT, NO UI FLICKER)
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _silentRefresh();
    });
  }

  // ==============================
  // 🔄 SILENT REFRESH FUNCTION
  // ==============================
  Future<void> _silentRefresh() async {
    try {
      final data = await fetchFurniture(conditionFilter: 'Old');

      if (!mounted) return;

      // avoid unnecessary rebuild
      if (listEquals(data, _furnitureList)) return;

      setState(() {
        _furnitureList = data;
      });
    } catch (e) {
      debugPrint("Silent refresh error: $e");
    }
  }

  // ==============================
  // FETCH FUNCTION (UNCHANGED)
  // ==============================
  Future<List<Map<String, dynamic>>> fetchFurniture({
    String? query,
    String? conditionFilter,
    int offset = 0,
    int limit = 48,
  }) async {
    var qb = supabase
        .from('furniture')
        .select('''
      id,
      name,
      price,
      category_id,
      categories(name),
      furniture_images(image_url),
      condition,
      stock,
      seller_id,
      uploaded_by_role,
      public_profiles!seller_id(phone),
      age,
      quality,
      created_at
    ''')
        .eq('is_active', true)
        .eq('is_sold', false);

    if (conditionFilter != null && conditionFilter.trim().isNotEmpty) {
      qb = qb.ilike('condition', '%${conditionFilter.trim()}%');
    }

    if (query != null && query.trim().isNotEmpty) {
      qb = qb.ilike('name', '%${query.trim()}%');
    }

    final data =
        await qb
                .order('created_at', ascending: false)
                .range(offset, offset + limit - 1)
            as List<dynamic>;

    final result = data.map<Map<String, dynamic>>((f) {
      final mapF = Map<String, dynamic>.from(f);
      final images = (mapF['furniture_images'] as List?) ?? [];
      mapF['image_url'] = images.isNotEmpty ? images[0]['image_url'] : null;
      return mapF;
    }).toList();

    if (mounted) setState(() => _furnitureList = result);

    return result;
  }

  // ==============================
  // FILTER LOGIC (UNCHANGED)
  // ==============================
  List<Map<String, dynamic>> get _filteredFurniture {
    if (_searchQuery.isEmpty) return _furnitureList;

    return _furnitureList.where((item) {
      final name = item['name'].toString().toLowerCase();
      return name.contains(_searchQuery.toLowerCase());
    }).toList();
  }

  // ==============================
  // ADD TO CART (UNCHANGED)
  // ==============================
  Future<void> addToCart(Map<String, dynamic> item) async {
    final userId = supabase.auth.currentUser?.id;

    if (userId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please login first")));
      return;
    }

    final cartService = CartService(supabase: supabase);

    await cartService.addToCart(
      userId,
      CartItem(
        id: 0,
        furnitureId: item['id'],
        name: item['name'],
        price: (item['price'] as num).toDouble(),
        imageUrl: item['image_url'],
        quantity: 1,
      ),
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("${item['name']} added to cart")));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 600;

    final furnitureList = _filteredFurniture;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F3),

      appBar: AppBar(
        elevation: 3,
        backgroundColor: const Color(0xFF6D4C41),
        foregroundColor: Colors.white,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chair_alt_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              "Old Furniture",
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ],
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),

      body: Column(
        children: [
          // 🔍 SEARCH (UNCHANGED)
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: "Search old furniture...",
                prefixIcon: Icon(Icons.search, color: Colors.brown.shade400),
                filled: true,
                fillColor: const Color(0xFFFFF8E1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // 🪑 GRID (UNCHANGED UI)
          Expanded(
            child: furnitureList.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: isLargeScreen ? 3 : 2,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 0.55,
                    ),
                    itemCount: furnitureList.length,
                    itemBuilder: (context, index) {
                      final item = furnitureList[index];

                      return Stack(
                        children: [
                          FurnitureCard(
                            item: item,

                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(),
                                  settings: RouteSettings(
                                    arguments: {'id': item['id']},
                                  ),
                                ),
                              );
                            },

                            onAddToCart: () async {
                              final isCustomerItem =
                                  item['uploaded_by_role'] == 'customer';

                              final phone = item['public_profiles']?['phone'];

                              if (isCustomerItem) {
                                if (phone != null &&
                                    phone.toString().isNotEmpty) {
                                  final Uri url = Uri.parse("tel:$phone");
                                  await launchUrl(url);
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        "Phone number not available",
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                await addToCart(item);
                              }
                            },
                          ),

                          // ✏️ EDIT BUTTON (UNCHANGED)
                          if (item['seller_id'] ==
                                  supabase.auth.currentUser?.id &&
                              item['uploaded_by_role'] == 'customer')
                            Positioned(
                              top: 8,
                              right: 8,
                              child: GestureDetector(
                                onTap: () async {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CustomerEditOldFurnitureScreen(
                                            furnitureId: item['id'],
                                          ),
                                    ),
                                  );

                                  // 🔥 REFRESH AFTER EDIT (NOW USING SAME SYSTEM)
                                  await _silentRefresh();
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.brown,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Icon(
                                    Icons.edit,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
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
