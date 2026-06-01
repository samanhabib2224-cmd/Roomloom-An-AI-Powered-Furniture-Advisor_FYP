import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../admin_theme.dart';

class EditProductScreen extends StatefulWidget {
  final Map<String, dynamic> product;
  const EditProductScreen({super.key, required this.product});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  final _nameRegex = RegExp(r'^[A-Za-z0-9 ]+$'); // letters + numbers allowed

  late TextEditingController nameController;
  late TextEditingController priceController;

  String selectedCondition = 'New';
  String selectedCategory = '';
  bool isFeatured = false;
  bool isActive = true;
  bool isSaving = false;

  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> images = [];

  String? errorText;

  @override
  void initState() {
    super.initState();
    final p = widget.product;

    nameController = TextEditingController(text: p['name']);
    priceController = TextEditingController(text: p['price']?.toString() ?? '');

    selectedCondition = p['condition'] ?? 'New';
    isFeatured = p['is_featured'] ?? false;
    isActive = p['is_active'] ?? true;
    selectedCategory = p['categories']?['name'] ?? '';
    images = List<Map<String, dynamic>>.from(p['furniture_images'] ?? []);

    fetchCategories();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      Navigator.pop(context);
    }
  }

  Future<void> fetchCategories() async {
    final res = await supabase.from('categories').select('id, name');
    categories = (res as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    setState(() {});
  }

  bool _validate() {
    final name = nameController.text.trim();
    final priceText = priceController.text.trim();

    // Product Name
    if (name.isEmpty) {
      errorText = 'Product name is required';
      return false;
    }

    if (name.length < 3) {
      errorText = 'Product name too short';
      return false;
    }

    if (!_nameRegex.hasMatch(name)) {
      errorText = 'Only letters and numbers allowed in name';
      return false;
    }

    // Price
    if (priceText.isEmpty) {
      errorText = 'Price is required';
      return false;
    }

    final price = double.tryParse(priceText);

    if (price == null) {
      errorText = 'Price must be numeric';
      return false;
    }

    if (price <= 0) {
      errorText = 'Price must be greater than 0';
      return false;
    }

    if (price > 10000000) {
      errorText = 'Price is too large';
      return false;
    }

    // Category check
    if (selectedCategory.isEmpty) {
      errorText = 'Please select a category';
      return false;
    }

    // Condition check
    if (selectedCondition.isEmpty) {
      errorText = 'Please select condition';
      return false;
    }

    errorText = null;
    return true;
  }

  Future<void> saveChanges() async {
    if (!_validate()) {
      setState(() {});
      return;
    }

    setState(() => isSaving = true);
    try {
      final categoryId = categories.firstWhere(
        (c) => c['name'] == selectedCategory,
      )['id'];

      await supabase
          .from('furniture')
          .update({
            'name': nameController.text.trim(),
            'price': double.parse(priceController.text),
            'condition': selectedCondition,
            'category_id': categoryId,
            'is_featured': isFeatured,
            'is_active': isActive,
            //  'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', widget.product['id']);

      if (!mounted) return;
      Navigator.pop(context, true);
    } finally {
      setState(() => isSaving = false);
    }
  }

  Future<void> removeImage(int id) async {
    await supabase.from('furniture_images').delete().eq('id', id);
    images.removeWhere((i) => i['id'] == id);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminTheme.background,
      appBar: AppBar(
        elevation: 8,
        centerTitle: true,
        title: const Text(
          'Edit Product',
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blueAccent, Colors.lightBlueAccent],
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            if (errorText != null)
              Text(errorText!, style: const TextStyle(color: Colors.red)),

            _card(
              title: 'Images',
              child: Wrap(
                spacing: 20,
                runSpacing: 20,
                children: images.map((img) {
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          img['image_url'],
                          width: 200,
                          height: 160,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        right: 5,
                        top: 5,
                        child: InkWell(
                          onTap: () => removeImage(img['id']),
                          child: const CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.red,
                            child: Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 20),

            _card(
              title: 'Product Info',
              child: Column(
                children: [
                  _field('Product Name', nameController),
                  TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      labelText: 'Price',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  _dropdown(
                    'Condition',
                    selectedCondition,
                    const ['New', 'Old'],
                    (v) {
                      setState(() => selectedCondition = v!);
                    },
                  ),
                  _dropdown(
                    'Category',
                    selectedCategory,
                    categories.map((e) => e['name'] as String).toList(),
                    (v) => setState(() => selectedCategory = v!),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            _card(
              title: 'Status',
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Featured'),
                    value: isFeatured,
                    onChanged: (v) => setState(() => isFeatured = v),
                  ),
                  SwitchListTile(
                    title: const Text('Active'),
                    value: isActive,
                    onChanged: (v) => setState(() => isActive = v),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _btn('Cancel', Colors.grey, () => Navigator.pop(context)),
                const SizedBox(width: 14),
                _btn(
                  'Save Changes',
                  Colors.blueAccent,
                  saveChanges,
                  loading: isSaving,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.shade50,
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController c, {
    TextInputType keyboard = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        keyboardType: keyboard,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.grey.shade100,
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: value.isEmpty ? null : value,
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          filled: true,
          fillColor: Colors.grey.shade100,
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Widget _btn(
    String text,
    Color color,
    VoidCallback onTap, {
    bool loading = false,
  }) {
    return ElevatedButton(
      onPressed: loading ? null : onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      ),
      child: loading
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2,
              ),
            )
          : Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
    );
  }
}
