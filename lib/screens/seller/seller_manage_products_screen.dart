import 'package:flutter/material.dart';
import 'package:roomloom/screens/seller/seller_edit_product_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:roomloom/screens/seller/seller_add_product_screen.dart';

class SellerManageProductsScreen extends StatefulWidget {
  const SellerManageProductsScreen({super.key});

  @override
  State<SellerManageProductsScreen> createState() =>
      _SellerManageProductsScreenState();
}

class _SellerManageProductsScreenState
    extends State<SellerManageProductsScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchSellerProducts();
  }

  Future<void> _fetchSellerProducts() async {
    setState(() => _loading = true);
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;
      final List<Map<String, dynamic>> data = await supabase
          .from('furniture')
          .select('''
      id,
      name,
      price,
      category_id,
      categories(name),
      furniture_images(image_url),
      condition,
      description,
      color,
      created_at
    ''')
          .eq('seller_id', user.id)
          .order('created_at', ascending: false);

      final List<dynamic> rawList = data as List<dynamic>;

      final result = rawList.map((f) {
        final mapF = Map<String, dynamic>.from(f as Map);
        final images = (mapF['furniture_images'] as List<dynamic>?) ?? [];
        mapF['image_url'] = images.isNotEmpty ? images[0]['image_url'] : null;
        return mapF;
      }).toList();

      if (mounted) setState(() => _products = result);
    } catch (e) {
      debugPrint('Error fetching products: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load products')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goToAddProduct() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SellerAddProductScreen()),
    );
    if (result == true) _fetchSellerProducts();
  }

  void _goToEditProduct(Map<String, dynamic> product) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SellerEditProductScreen(
          productId: product['id'], // ✅ FIXED
        ),
      ),
    );

    if (result == true) {
      _fetchSellerProducts(); // refresh list
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6D4C41),
        title: const Text(
          'Manage Products',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
          ? const Center(
              child: Text(
                'No products found.\nAdd new ones!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: isLargeScreen ? 3 : 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.7,
                ),
                itemCount: _products.length,
                itemBuilder: (context, index) {
                  final product = _products[index];
                  return Stack(
                    children: [
                      _SellerFurnitureCard(item: product),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: GestureDetector(
                          onTap: () => _goToEditProduct(product),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.brown.shade700,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.edit,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _goToAddProduct,
        backgroundColor: const Color(0xFF6D4C41),
        tooltip: "Add New Product",
        child: const Icon(Icons.add),
      ),
    );
  }
}

// ---------------------- SELLER CARD WIDGET ----------------------
class _SellerFurnitureCard extends StatelessWidget {
  final Map<String, dynamic> item;

  const _SellerFurnitureCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final imageUrl = item['image_url'] as String?;
    final name = item['name'] ?? 'Unnamed';
    final price = item['price'] ?? '-';
    final categoryName = (item['categories'] as Map?)?['name'] ?? 'N/A';
    // final description = item['description'] ?? '';
    // final color = item['color'] ?? '';

    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- Product Image ---
          Expanded(
            child: imageUrl != null
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    width: double.infinity,
                  )
                : const Icon(Icons.image_not_supported, size: 60),
          ),

          // --- Product Info ---
          Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    //color: Color(0xFF3E2723),
                    color: Color(0xFF5D4037),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'Category: $categoryName',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 4),
                Text(
                  'Rs. $price',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF5D4037),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
