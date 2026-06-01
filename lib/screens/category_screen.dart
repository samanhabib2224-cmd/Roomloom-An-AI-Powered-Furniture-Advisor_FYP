// lib/screens/category_furniture_screen.dart
// ignore_for_file: unnecessary_null_comparison, unnecessary_type_check, duplicate_ignore, use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/furniture_card.dart';
import '../services/cart_service.dart';
import '../models/cart_item.dart';
import '../screens/product_detail_screen.dart';
import '../theme/app_theme.dart';

class CategoryFurnitureScreen extends StatefulWidget {
  final String categoryName;
  const CategoryFurnitureScreen({super.key, required this.categoryName});

  @override
  State<CategoryFurnitureScreen> createState() =>
      _CategoryFurnitureScreenState();
}

class _CategoryFurnitureScreenState extends State<CategoryFurnitureScreen> {
  bool isLoading = true;
  String? errorMsg;
  int? _categoryId;
  List<Map<String, dynamic>> items = []; // normalized for UI
  String selectedFilter = 'LowToHigh';

  @override
  void initState() {
    super.initState();
    _loadCategoryAndFurniture();
  }

  Future<void> _loadCategoryAndFurniture() async {
    setState(() {
      isLoading = true;
      errorMsg = null;
      _categoryId = null;
      items = [];
    });

    try {
      final supabase = Supabase.instance.client;

      // 1) fetch category row(s) by name (case-insensitive)
      final rawCatResp = await supabase
          .from('categories')
          .select('id, name')
          .ilike('name', widget.categoryName);

      debugPrint(
        'DEBUG: rawCatResp => $rawCatResp (${rawCatResp.runtimeType})',
      );

      if (rawCatResp == null) {
        setState(() {
          errorMsg = "No response when fetching categories.";
          isLoading = false;
        });
        return;
      }

      // normalize categories response
      List<Map<String, dynamic>> catList = [];
      if (rawCatResp is List) {
        catList = rawCatResp
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } else if (rawCatResp is Map) {
        catList = [Map<String, dynamic>.from(rawCatResp as Map)];
      } else {
        setState(() {
          errorMsg =
              "Unexpected categories response type: ${rawCatResp.runtimeType}";
          isLoading = false;
        });
        return;
      }

      if (catList.isEmpty) {
        setState(() {
          errorMsg = "Category '${widget.categoryName}' not found.";
          isLoading = false;
        });
        return;
      }

      // choose best match
      final lowerTarget = widget.categoryName.trim().toLowerCase();
      Map<String, dynamic> chosenCat = catList.firstWhere(
        (c) => (c['name']?.toString().trim().toLowerCase() == lowerTarget),
        orElse: () => catList.first,
      );

      debugPrint('DEBUG: chosenCat => $chosenCat');

      // parse id robustly
      int parsedCatId = 0;
      final rawId = chosenCat['id'];
      if (rawId is int) {
        parsedCatId = rawId;
      } else if (rawId is String) {
        parsedCatId = int.tryParse(rawId) ?? 0;
      } else if (rawId != null) {
        parsedCatId = int.tryParse(rawId.toString()) ?? 0;
      }

      debugPrint(
        'DEBUG: parsedCatId => $parsedCatId (type ${parsedCatId.runtimeType})',
      );

      if (parsedCatId <= 0) {
        setState(() {
          errorMsg = "Invalid category id for '${widget.categoryName}'.";
          isLoading = false;
        });
        return;
      }

      _categoryId = parsedCatId;

      // --- IMPORTANT: ensure we call .eq with a non-null int variable ---
      final int catIdToQuery = _categoryId!;

      // 2) Fetch furniture rows with strict check and full error handling
      debugPrint(
        'DEBUG: about to query furniture where category_id = $catIdToQuery',
      );

      final rawFurnResp = await supabase
          .from('furniture')
          .select(
            '*, furniture_images(image_url), uploaded_by_role, public_profiles!seller_id(phone)',
          )
          .eq('category_id', catIdToQuery)
          .eq('is_active', true);

      debugPrint(
        'DEBUG: rawFurnResp => $rawFurnResp (${rawFurnResp.runtimeType})',
      );

      if (rawFurnResp == null) {
        setState(() {
          items = [];
          isLoading = false;
        });
        return;
      }

      // normalize furniture response
      List<Map<String, dynamic>> rawList = [];
      // ignore: unnecessary_type_check
      if (rawFurnResp is List) {
        rawList = rawFurnResp
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } else if (rawFurnResp is Map) {
        rawList = [Map<String, dynamic>.from(rawFurnResp as Map)];
      } else {
        setState(() {
          errorMsg =
              "Unexpected furniture response type: ${rawFurnResp.runtimeType}";
          isLoading = false;
        });
        return;
      }

      debugPrint(
        'DEBUG: loaded ${rawList.length} furniture rows for category_id=$catIdToQuery',
      );

      // normalize items (same as before)...
      final normalized = rawList.map((raw) {
        String? imageUrl;
        try {
          final imgs = raw['furniture_images'];
          if (imgs is List && imgs.isNotEmpty) {
            imageUrl = imgs[0]['image_url']?.toString();
          }
        } catch (_) {}
        imageUrl ??= raw['image_url']?.toString();

        final price = double.tryParse(raw['price']?.toString() ?? '') ?? 0.0;
        final condRaw = (raw['condition']?.toString() ?? '').trim();
        final condition =
            (condRaw.toLowerCase() == 'old' || condRaw.toLowerCase() == 'used')
            ? 'Old'
            : 'New';

        return <String, dynamic>{
          'id': raw['id'] ?? 0,
          'name': raw['name'] ?? 'Unnamed',
          'price': price,
          'image_url': imageUrl,
          'condition': condition,
          'stock': raw['stock'] ?? 0,
          'uploaded_by_role': raw['uploaded_by_role'],
          'public_profiles': raw['public_profiles'],
          'categories': {
            'name': chosenCat['name']?.toString() ?? widget.categoryName,
          },
          'furniture_images': (imageUrl != null)
              ? [
                  {'image_url': imageUrl},
                ]
              : [],
          'raw': raw,
        };
      }).toList();

      normalized.sort(
        (a, b) => (a['price'] as double).compareTo((b['price'] as double)),
      );

      setState(() {
        items = normalized;
        isLoading = false;
        errorMsg = null;
      });
    } on PostgrestException catch (pgErr) {
      debugPrint(
        'PostgrestException => message: ${pgErr.message}, details:${pgErr.details}, hint:${pgErr.hint}',
      );
      setState(() {
        errorMsg = 'Database error: ${pgErr.message}';
        isLoading = false;
      });
    } catch (e, st) {
      debugPrint('_loadCategoryAndFurniture unexpected error: $e\n$st');
      setState(() {
        errorMsg = e.toString();
        isLoading = false;
      });
    }
  }

  void _changeFilter(String filter) {
    if (filter == selectedFilter) return;
    setState(() {
      selectedFilter = filter;
    });
    items.sort((a, b) {
      final aP = (a['price'] as double?) ?? 0.0;
      final bP = (b['price'] as double?) ?? 0.0;
      return (filter == 'LowToHigh') ? aP.compareTo(bP) : bP.compareTo(aP);
    });
  }

  Future<void> _addToCart(Map<String, dynamic> item) async {
    if ((item['stock'] ?? 0) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This item is out of stock')),
      );
      return;
    }
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please login to add to cart')),
      );
      return;
    }
    final cartSvc = CartService(supabase: Supabase.instance.client);
    await cartSvc.addToCart(
      userId,
      CartItem(
        id: 0,
        furnitureId: (item['id'] as int?) ?? 0,
        name: (item['name'] as String?) ?? 'Unnamed',
        price: (item['price'] as double?) ?? 0.0,
        imageUrl: (item['image_url'] as String?),
        quantity: 1,
      ),
    );
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("${item['name']} added to cart")));
  }

  @override
  Widget build(BuildContext context) {
    final theme = AppTheme.lightTheme;
    final isLarge = MediaQuery.of(context).size.width > 600;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryName, style: GoogleFonts.poppins()),
        backgroundColor: theme.primaryColor,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : (errorMsg != null)
          ? Center(
              child: Text(errorMsg!, style: TextStyle(color: Colors.red)),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: Text(
                          'Low → High',
                          style: TextStyle(
                            color: selectedFilter == 'LowToHigh'
                                ? Colors.white
                                : theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                        selected: selectedFilter == 'LowToHigh',
                        onSelected: (_) => _changeFilter('LowToHigh'),
                        selectedColor: theme.primaryColor,
                        backgroundColor: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(
                          'High → Low',
                          style: TextStyle(
                            color: selectedFilter == 'HighToLow'
                                ? Colors.white
                                : theme.textTheme.bodyMedium?.color,
                          ),
                        ),
                        selected: selectedFilter == 'HighToLow',
                        onSelected: (_) => _changeFilter('HighToLow'),
                        selectedColor: theme.primaryColor,
                        backgroundColor: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${items.length} items',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: items.isEmpty
                      ? Center(
                          child: Text(
                            'No furniture found in this category',
                            style: GoogleFonts.poppins(),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: isLarge ? 3 : 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.56,
                              ),
                          itemCount: items.length,
                          itemBuilder: (context, idx) {
                            final item = items[idx];
                            final cardItem = {
                              'id': item['id'],
                              'name': item['name'],
                              'price': item['price'],
                              'image_url': item['image_url'],
                              'condition': item['condition'],
                              'stock': item['stock'] ?? 0,
                              'categories': item['categories'],
                              'furniture_images': item['furniture_images'],
                              'public_profiles': item['public_profiles'],
                              'uploaded_by_role': item['uploaded_by_role'],
                            };

                            return Stack(
                              children: [
                                FurnitureCard(
                                  item: cardItem,
                                  onTap: () {
                                    final fid = (cardItem['id'] as int?) ?? 0;
                                    if (fid > 0) {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const ProductDetailScreen(),
                                          settings: RouteSettings(
                                            arguments: {'id': fid},
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  onAddToCart: () async {
                                    final isCustomerItem =
                                        cardItem['uploaded_by_role'] ==
                                        'customer';

                                    final phone =
                                        cardItem['public_profiles']?['phone'];

                                    if (isCustomerItem) {
                                      // 📞 Contact seller
                                      if (phone != null &&
                                          phone.toString().isNotEmpty) {
                                        final Uri url = Uri.parse("tel:$phone");
                                        await launchUrl(url);
                                      } else {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              "Phone No not available",
                                            ),
                                          ),
                                        );
                                      }
                                    } else {
                                      // 🛒 Add to cart
                                      _addToCart(cardItem);
                                    }
                                  },
                                ),

                                // small badge
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          (cardItem['condition']
                                                  ?.toString()
                                                  .toLowerCase() ==
                                              'new')
                                          ? theme.primaryColor
                                          : theme.colorScheme.secondary,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      (cardItem['condition'] ?? 'New')
                                          .toString()
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                //Stock badge
                                if (cardItem['uploaded_by_role'] != 'customer')
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (cardItem['stock'] ?? 0) > 0
                                            ? Colors.green
                                            : Colors.red,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        (cardItem['stock'] ?? 0) > 0
                                            ? 'In stock'
                                            : 'Out of stock',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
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
}
