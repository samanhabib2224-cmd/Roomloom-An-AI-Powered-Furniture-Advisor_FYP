// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roomloom/models/cart_item.dart';
import 'package:roomloom/screens/product_detail_screen.dart';
import 'package:roomloom/services/cart_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/furniture_card.dart';

class NewFurnitureScreen extends StatefulWidget {
  const NewFurnitureScreen({super.key});

  @override
  State<NewFurnitureScreen> createState() => _NewFurnitureScreenState();
}

class _NewFurnitureScreenState extends State<NewFurnitureScreen> {
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _furnitureList = [];
  String _searchQuery = '';

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();

    _loadFurniture();

    // 🔥 silent auto refresh (no UI flicker)
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _loadFurniture(silent: true);
    });
  }

  // ==============================
  // FETCH DATA FUNCTION
  // ==============================
  Future<void> _loadFurniture({bool silent = false}) async {
    try {
      final data = await fetchFurniture(conditionFilter: 'New');

      if (!mounted) return;

      // avoid unnecessary UI rebuild
      if (listEquals(data, _furnitureList)) return;

      setState(() {
        _furnitureList = data;
      });
    } catch (e) {
      debugPrint("Error loading furniture: $e");
    }
  }

  // ==============================
  // SUPABASE FETCH FUNCTION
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
          created_at
        ''')
        .eq('is_active', true);

    if (conditionFilter != null && conditionFilter.isNotEmpty) {
      qb = qb.ilike('condition', '%$conditionFilter%');
    }

    if (query != null && query.isNotEmpty) {
      qb = qb.ilike('name', '%$query%');
    }

    final data =
        await qb
                .order('created_at', ascending: false)
                .range(offset, offset + limit - 1)
            as List<dynamic>;

    return data.map<Map<String, dynamic>>((f) {
      final mapF = Map<String, dynamic>.from(f);

      final images = (mapF['furniture_images'] as List?) ?? [];
      mapF['image_url'] = images.isNotEmpty ? images[0]['image_url'] : null;

      return mapF;
    }).toList();
  }

  // ==============================
  // FILTERED SEARCH (LOCAL)
  // ==============================
  List<Map<String, dynamic>> get _filteredFurniture {
    if (_searchQuery.isEmpty) return _furnitureList;

    return _furnitureList.where((item) {
      final name = item['name'].toString().toLowerCase();
      return name.contains(_searchQuery.toLowerCase());
    }).toList();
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
              "New Furniture",
              style: GoogleFonts.poppins(color: Colors.white),
            ),
          ],
        ),
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),

      // ==============================
      // BODY (NO FUTURE BUILDER)
      // ==============================
      body: Column(
        children: [
          // --- SEARCH BAR ---
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: "Search furniture...",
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

          // ==============================
          // GRID
          // ==============================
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

                      return FurnitureCard(
                        item: item,

                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ProductDetailScreen(),
                              settings: RouteSettings(arguments: item),
                            ),
                          );
                        },

                        onAddToCart: () async {
                          final int stock = item['stock'] ?? 0;

                          if (stock <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Out of stock")),
                            );
                            return;
                          }

                          final userId =
                              Supabase.instance.client.auth.currentUser?.id;

                          if (userId == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Please login")),
                            );
                            return;
                          }

                          final cartService = CartService(
                            supabase: Supabase.instance.client,
                          );

                          await cartService.addToCart(
                            userId,
                            CartItem(
                              id: 0,
                              furnitureId: item['id'],
                              name: item['name'],
                              price: double.parse(item['price'].toString()),
                              imageUrl: item['image_url'],
                              quantity: 1,
                            ),
                          );

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text("${item['name']} added to cart"),
                            ),
                          );
                        },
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
