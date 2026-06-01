// ignore_for_file: , prefer_final_fields, unused_element, prefer_final_fields, prefer_final_fields

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';

class SellerEditProductScreen extends StatefulWidget {
  final int productId;
  const SellerEditProductScreen({super.key, required this.productId});

  @override
  State<SellerEditProductScreen> createState() =>
      _SellerEditProductScreenState();
}

class _SellerEditProductScreenState extends State<SellerEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;

  Map<String, dynamic>? product;

  late TextEditingController _nameController;
  late TextEditingController _priceController;
  late TextEditingController _descriptionController;
  late TextEditingController _colorController;
  late TextEditingController _stockController;

  List<Map<String, dynamic>> _networkImages = [];
  // ignore: prefer_final_fields
  List<Map<String, dynamic>> _deletedNetworkImages = [];
  // ignore: prefer_final_fields
  List<XFile> _newImages = [];

  bool _loading = true;

  //=========================VALIDATORS=================
  // ✅ Required
  String? _required(String? v) {
    if (v == null || v.trim().isEmpty) return "Required field";
    return null;
  }

  // ✅ Alphabets only (Name, Color)
  String? _alphaValidator(String? v) {
    if (v == null || v.trim().isEmpty) return "Required field";

    if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(v.trim())) {
      return "Only alphabets allowed";
    }
    return null;
  }

  // ✅ Price (> 0)
  String? _priceValidator(String? v) {
    if (v == null || v.trim().isEmpty) return "Price is required";

    final price = double.tryParse(v);
    if (price == null) return "Enter valid price";

    if (price <= 0) return "Price must be greater than 0";

    return null;
  }

  // ✅ Stock (non-negative integer)
  String? _stockValidator(String? v) {
    if (v == null || v.trim().isEmpty) return "Required field";

    final num = int.tryParse(v);
    if (num == null) return "Enter valid number";

    if (num < 0) return "Stock cannot be negative";

    return null;
  }
  // ================= FETCH PRODUCT (WORKING VERSION) =================

  Future<void> fetchProduct() async {
    final data = await _supabase
        .from('furniture')
        .select('''
          *,
          furniture_images (
            id,
            image_url
          )
        ''')
        .eq('id', widget.productId)
        .single();

    product = data;

    _nameController = TextEditingController(text: data['name'] ?? '');
    _priceController = TextEditingController(
      text: data['price']?.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: data['description'] ?? '',
    );
    _colorController = TextEditingController(text: data['color'] ?? '');

    _stockController = TextEditingController(
      text: data['stock']?.toString() ?? '0',
    );

    _networkImages = List<Map<String, dynamic>>.from(
      data['furniture_images'] ?? [],
    );

    setState(() => _loading = false);
  }

  @override
  void initState() {
    super.initState();
    fetchProduct();
  }

  void _removeNetworkImage(Map<String, dynamic> img) {
    setState(() {
      _networkImages.remove(img);
      _deletedNetworkImages.add(img);
    });
  }

  // ignore: unused_element
  void _removeNewImage(XFile file) {
    setState(() => _newImages.remove(file));
  }

  // ================= UPDATE PRODUCT =================

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final sellerId = _supabase.auth.currentUser!.id;

      // UPDATE TEXT DATA
      await _supabase
          .from('furniture')
          .update({
            'name': _nameController.text.trim(),
            'price': double.parse(_priceController.text),
            'description': _descriptionController.text.trim(),
            'color': _colorController.text.trim(),
            'stock': int.tryParse(_stockController.text.trim()) ?? 0,
          })
          .eq('id', widget.productId);

      // DELETE IMAGES
      for (var img in _deletedNetworkImages) {
        final imageUrl = img['image_url'];
        final imageId = img['id'];

        if (imageUrl == null || imageId == null) continue;

        final split = imageUrl.split('seller-products/');
        if (split.length < 2) continue;

        final filePath = split[1];

        await _supabase.storage.from('seller-products').remove([filePath]);

        await _supabase.from('furniture_images').delete().eq('id', imageId);
      }

      // UPLOAD NEW IMAGES
      for (var image in _newImages) {
        final fileName =
            "${DateTime.now().millisecondsSinceEpoch}_${image.name}";
        final path = "$sellerId/$fileName";

        final bytes = await image.readAsBytes();

        await _supabase.storage
            .from('seller-products')
            .uploadBinary(path, bytes);

        final publicUrl = _supabase.storage
            .from('seller-products')
            .getPublicUrl(path);

        await _supabase.from('furniture_images').insert({
          'furniture_id': widget.productId,
          'image_url': publicUrl,
        });
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Update error: $e");
    }

    if (mounted) setState(() => _loading = false);
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Edit Product")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildField("Name", _nameController),
              _buildField(
                "Price",
                _priceController,
                keyboard: TextInputType.number,
              ),
              _buildField("Color", _colorController),
              _buildField("Description", _descriptionController, maxLines: 3),
              _buildField(
                "Stock Quantity",
                _stockController,
                keyboard: TextInputType.number,
              ),
              const SizedBox(height: 20),
              _buildImageSection(),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _updateProduct,
                child: const Text("Update Product"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,

        // ✅ INPUT FORMATTERS
        inputFormatters: [
          if (label == "Price")
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          if (label == "Stock Quantity") FilteringTextInputFormatter.digitsOnly,
          if (label == "Name" || label == "Color")
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
        ],

        // ✅ VALIDATORS
        validator: (value) {
          if (label == "Name" || label == "Color") {
            return _alphaValidator(value);
          } else if (label == "Price") {
            return _priceValidator(value);
          } else if (label == "Stock Quantity") {
            return _stockValidator(value);
          } else {
            return _required(value);
          }
        },

        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
    );
  }

  Widget _buildImageSection() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ..._networkImages.map(
          (img) => Stack(
            children: [
              Image.network(
                img['image_url'],
                height: 100,
                width: 100,
                fit: BoxFit.cover,
              ),
              Positioned(
                right: 0,
                child: GestureDetector(
                  onTap: () => _removeNetworkImage(img),
                  child: const Icon(Icons.close, color: Colors.red),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () async {
            final picker = ImagePicker();
            final files = await picker.pickMultiImage();
            if (files.isNotEmpty) {
              setState(() => _newImages.addAll(files));
            }
          },
        ),
      ],
    );
  }
}
