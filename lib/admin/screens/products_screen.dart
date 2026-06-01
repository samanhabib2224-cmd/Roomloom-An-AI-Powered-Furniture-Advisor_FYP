import 'package:flutter/material.dart';
import 'package:roomloom/admin/screens/edit_product_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../admin_theme.dart';

class ProductsScreen extends StatefulWidget {
  final DateTimeRange? dateRange;
  const ProductsScreen({super.key, this.dateRange});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  bool isLoading = true;
  List<Map<String, dynamic>> products = [];

  List<String> categories = [
    'All',
    'Guestroom',
    'Living Room',
    'Bedroom',
    'Office',
  ];
  List<String> conditions = ['All', 'New', 'Old'];

  String selectedCategory = 'All';
  String selectedCondition = 'All';

  // Pagination
  int currentPage = 1;
  int pageSize = 10;

  // Sorting
  String? sortedColumn;
  bool ascending = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
  }

  /// ------------------ FETCH PRODUCTS ------------------
  Future<void> fetchProducts() async {
    setState(() => isLoading = true);

    int from = (currentPage - 1) * pageSize;
    int to = currentPage * pageSize - 1;

    try {
      // Base query
      var baseQuery = supabase.from('furniture').select('''
        id,
        name,
        price,
        condition,
        is_featured,
        is_active,
        categories(name),
        furniture_images(image_url),
        seller:profiles!furniture_seller_id_fkey (
          name,
          phone
        )
      ''');

      // Filters
      var filteredQuery = baseQuery;

      if (selectedCategory != 'All') {
        filteredQuery = filteredQuery.eq('categories.name', selectedCategory);
      }
      if (selectedCondition != 'All') {
        filteredQuery = filteredQuery.eq('condition', selectedCondition);
      }

      // Sorting
      PostgrestTransformBuilder sortedQuery;
      if (sortedColumn != null) {
        String column = sortedColumn!;
        if (column == 'category') column = 'categories.name';
        sortedQuery = filteredQuery.order(column, ascending: ascending);
      } else {
        sortedQuery = filteredQuery.order('created_at', ascending: false);
      }

      // Pagination
      final response = await sortedQuery.range(from, to);

      setState(() {
        products = (response as List<dynamic>)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching products: $e');
      setState(() => isLoading = false);
    }
  }

  /// ------------------ PAGINATION ------------------
  void nextPage() {
    setState(() {
      currentPage++;
      fetchProducts();
    });
  }

  void prevPage() {
    if (currentPage == 1) return;
    setState(() {
      currentPage--;
      fetchProducts();
    });
  }

  /// ------------------ SORTING ------------------
  void onSort(String column) {
    setState(() {
      if (sortedColumn == column) {
        ascending = !ascending;
      } else {
        sortedColumn = column;
        ascending = true;
      }
      fetchProducts();
    });
  }

  /// ------------------ PRODUCT ACTIONS ------------------
  Future<void> deactivateProduct(Map<String, dynamic> p) async {
    await supabase
        .from('furniture')
        .update({'is_active': false})
        .eq('id', p['id']);
    fetchProducts();
  }

  Future<void> activateProduct(Map<String, dynamic> p) async {
    await supabase
        .from('furniture')
        .update({'is_active': true})
        .eq('id', p['id']);
    fetchProducts();
  }

  void editProduct(Map<String, dynamic> p) async {
    final updated = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditProductScreen(product: p)),
    );

    if (updated == true) {
      fetchProducts();
    }
  }

  /// ------------------ UI ------------------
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
            _buildFilters(),
            const SizedBox(height: 20),
            Expanded(child: _buildTable()),
            const SizedBox(height: 12),
            _buildPagination(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Colors.blueAccent, Colors.lightBlueAccent],
      ),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Center(
      child: Text(
        'Products Detail Panel',
        style: AdminTheme.heading.copyWith(
          // fontSize: 28,
          color: Colors.white,
          shadows: const [
            Shadow(blurRadius: 10, color: Colors.white, offset: Offset(0, 0)),
          ],
        ),
      ),
    ),
  );

  Widget _buildFilters() {
    return Row(
      children: [
        _dropdown('Category', selectedCategory, categories, (v) {
          setState(() => selectedCategory = v!);
          fetchProducts();
        }),
        const SizedBox(width: 16),
        _dropdown('Condition', selectedCondition, conditions, (v) {
          setState(() => selectedCondition = v!);
          fetchProducts();
        }),
      ],
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        const SizedBox(height: 6),
        DropdownButton<String>(
          value: value,
          underline: const SizedBox(),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildTable() {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (products.isEmpty) return const Center(child: Text('No products found'));

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _TableHeader(
              onSort: onSort,
              sortedColumn: sortedColumn,
              ascending: ascending,
            ),

            /// Rows
            ...products.map(
              (p) => _TableRow(
                p: p,
                onEdit: editProduct,
                onDeactivate: deactivateProduct,
                onActivate: activateProduct,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPagination() => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      ElevatedButton(onPressed: prevPage, child: const Text('Prev')),
      const SizedBox(width: 16),
      Text('Page $currentPage'),
      const SizedBox(width: 16),
      ElevatedButton(onPressed: nextPage, child: const Text('Next')),
    ],
  );
}

/// -------------------- TABLE HEADER --------------------
class _TableHeader extends StatelessWidget {
  final Function(String column)? onSort;
  final String? sortedColumn;
  final bool ascending;

  const _TableHeader({this.onSort, this.sortedColumn, this.ascending = true});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Colors.blueAccent, Colors.lightBlueAccent],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _HeaderCell('Image', width: 80),
          _HeaderCell('Name', width: 200, onTap: () => onSort?.call('name')),
          _HeaderCell(
            'Category',
            width: 150,
            onTap: () => onSort?.call('category'),
          ),
          _HeaderCell('Seller', width: 160),
          _HeaderCell('Phone', width: 130),
          _HeaderCell('Condition', width: 100),
          _HeaderCell('Price', width: 100, onTap: () => onSort?.call('price')),
          _HeaderCell('Featured', width: 80),
          _HeaderCell('Status', width: 100),
          _HeaderCell('Actions', width: 120),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String text;
  final double width;
  final VoidCallback? onTap;

  const _HeaderCell(this.text, {required this.width, this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Center(
        child: InkWell(
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (onTap != null)
                const Icon(Icons.sort, color: Colors.white, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}

/// -------------------- TABLE ROW --------------------
class _TableRow extends StatefulWidget {
  final Map<String, dynamic> p;
  final Function(Map<String, dynamic>)? onEdit;
  final Function(Map<String, dynamic>)? onDeactivate;
  final Function(Map<String, dynamic>)? onActivate;

  const _TableRow({
    required this.p,
    this.onEdit,
    this.onDeactivate,
    this.onActivate,
  });

  @override
  State<_TableRow> createState() => _TableRowState();
}

class _TableRowState extends State<_TableRow> {
  bool isHover = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final images = (p['furniture_images'] ?? []) as List<dynamic>;
    final imageUrl = images.isNotEmpty ? images.first['image_url'] : null;
    final seller = p['seller'];
    final sellerName = seller != null ? seller['name'] ?? '-' : '-';
    final sellerPhone = seller != null ? seller['phone'] ?? '-' : '-';

    return MouseRegion(
      onEnter: (_) => setState(() => isHover = true),
      onExit: (_) => setState(() => isHover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isHover ? Colors.blue.shade50 : Colors.white,
          boxShadow: isHover
              ? [BoxShadow(color: Colors.blue.shade50, blurRadius: 8)]
              : [],
          border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Image
            SizedBox(
              width: 80,
              height: 60,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: imageUrl != null
                    ? Image.network(imageUrl, fit: BoxFit.cover)
                    : Container(color: Colors.grey[300]),
              ),
            ),
            const SizedBox(width: 16),

            // Name
            SizedBox(
              width: 200,
              child: Center(
                child: Text(p['name'] ?? '', overflow: TextOverflow.ellipsis),
              ),
            ),

            // Category
            SizedBox(
              width: 150,
              child: Center(
                child: Text(
                  p['categories']?['name'] ?? '',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            // Seller Name
            SizedBox(
              width: 160,
              child: Center(
                child: Text(
                  sellerName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),

            // Seller Phone
            SizedBox(
              width: 130,
              child: Center(
                child: Text(
                  sellerPhone,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ),

            // Condition Badge
            SizedBox(
              width: 100,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: p['condition'] == 'New'
                        ? const LinearGradient(
                            colors: [Colors.green, Colors.lightGreen],
                          )
                        : const LinearGradient(
                            colors: [Colors.orange, Colors.deepOrangeAccent],
                          ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    p['condition'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            // Price
            SizedBox(
              width: 100,
              child: Center(child: Text('Rs ${p['price'] ?? 0}')),
            ),

            // Featured
            SizedBox(
              width: 80,
              child: Center(
                child: Icon(
                  p['is_featured'] ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                ),
              ),
            ),

            // Status
            SizedBox(
              width: 100,
              child: Center(
                child: Text(
                  p['is_active'] == true ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: p['is_active'] == true ? Colors.green : Colors.red,
                  ),
                ),
              ),
            ),

            // Actions
            SizedBox(
              width: 120,
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      tooltip: 'Edit Product',
                      onPressed: () => widget.onEdit?.call(p),
                    ),
                    if (p['is_active'] == true)
                      IconButton(
                        icon: const Icon(Icons.block, color: Colors.red),
                        tooltip: 'Deactivate Product',
                        onPressed: () => widget.onDeactivate?.call(p),
                      )
                    else
                      IconButton(
                        icon: const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                        ),
                        tooltip: 'Activate Product',
                        onPressed: () => widget.onActivate?.call(p),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
