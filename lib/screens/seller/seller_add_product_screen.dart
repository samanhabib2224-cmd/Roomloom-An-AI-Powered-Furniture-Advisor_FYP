// ignore_for_file: use_build_context_synchronously, prefer_final_fields, unnecessary_import, avoid_print

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/category.dart' as model;
import '../../services/supabase_service.dart';

class SellerAddProductScreen extends StatefulWidget {
  const SellerAddProductScreen({super.key});

  @override
  State<SellerAddProductScreen> createState() => _SellerAddProductScreenState();
}

class _SellerAddProductScreenState extends State<SellerAddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;
  final _service = SupabaseService();

  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _colorController = TextEditingController();
  final _ageController = TextEditingController();
  final _qualityController = TextEditingController();
  final _stockController = TextEditingController();

  List<model.Category> _categories = [];
  model.Category? _selectedCategory;
  String _condition = 'New';

  bool _isFeatured = false; // toggle added

  List<XFile> _images = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final data = await _service.fetchCategories();
    if (mounted) {
      setState(() => _categories = data);
    }
  }

  // ============= VALIDATORS ==================
  // ✅ Required
  String? _required(String? v) {
    if (v == null || v.trim().isEmpty) return "Required field";
    return null;
  }

  // ✅ Alphabets only (Name, Color, Quality)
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

  // ✅ Integer non-negative (Age, Stock)
  String? _intValidator(String? v) {
    if (v == null || v.trim().isEmpty) return "Required field";

    final num = int.tryParse(v);
    if (num == null) return "Enter valid number";

    if (num < 0) return "Cannot be negative";

    return null;
  }
  // ================= IMAGE PICKER =================

  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text("Gallery"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Camera"),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();

    try {
      if (source == ImageSource.gallery) {
        final pickedFiles = await picker.pickMultiImage(imageQuality: 80);

        if (pickedFiles.isNotEmpty) {
          setState(() => _images.addAll(pickedFiles));
        }
      } else {
        final picked = await picker.pickImage(source: source, imageQuality: 80);

        if (picked != null) {
          setState(() => _images.add(picked));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Image error: $e")));
    }
  }

  // ================= AI AUTO TAGGING =================
  Future<Map<String, dynamic>> analyzeProductAI(XFile image) async {
    try {
      var request = http.MultipartRequest(
        "POST",
        Uri.parse("http://52.64.72.250:8000/analyze-product"),
        //Uri.parse("http://3.25.134.60:8000/analyze-product"),
      );

      request.fields['name'] = _nameController.text.trim();
      request.fields['color'] = _colorController.text.trim();

      request.files.add(await http.MultipartFile.fromPath('image', image.path));

      final response = await request.send();
      final respStr = await response.stream.bytesToString();

      final data = jsonDecode(respStr);

      // 🧠 SAFE FALLBACKS (IMPORTANT)
      return {
        "room_type": data["room_type"] ?? "living_room",
        "style": data["style"] ?? "modern",
        "color_family": data["color_family"] ?? "medium",
      };
    } catch (e) {
      print("AI ERROR: $e");

      // fallback so app NEVER breaks
      return {
        "room_type": "living_room",
        "style": "modern",
        "color_family": "medium",
      };
    }
  }
  // ================= SUBMIT PRODUCT =================

  Future<void> _submitProduct() async {
    if (!_formKey.currentState!.validate()) return;

    if (_images.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Add at least 1 image")));
      return;
    }

    setState(() => _loading = true);

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception("User not logged in");

      final sellerId = user.id;

      // 1️⃣ Insert furniture (is_active removed)
      //for AI
      // 🔥 AI CALL (FIRST IMAGE USE KARO)
      final aiTags = await analyzeProductAI(_images.first);

      final inserted = await _supabase
          .from('furniture')
          .insert({
            'name': _nameController.text.trim(),
            'category_id': _selectedCategory!.id,
            'price': double.parse(_priceController.text),
            'condition': _condition,
            'age': _condition == 'Old'
                ? int.tryParse(_ageController.text)
                : null,
            'quality': _condition == 'Old'
                ? _qualityController.text.trim()
                : null,
            'description': _descriptionController.text.trim(),
            'color': _colorController.text.trim(),
            'seller_id': sellerId,
            'is_featured': _isFeatured,
            'stock': int.tryParse(_stockController.text.trim()) ?? 0,
            // 🤖 AI SAFE INSERT
            'room_type': aiTags["room_type"] ?? "living_room",
            'style': aiTags["style"] ?? "modern",
            'color_family': aiTags["color_family"] ?? "medium",
          })
          .select()
          .single();

      final furnitureId = inserted['id'];

      // 2️⃣ Upload images
      for (var image in _images) {
        final fileName =
            "${DateTime.now().millisecondsSinceEpoch}_${image.name}";
        final path = "$sellerId/$fileName";

        Uint8List bytes = await image.readAsBytes();

        await _supabase.storage
            .from('seller-products')
            .uploadBinary(
              path,
              bytes,
              fileOptions: const FileOptions(upsert: false),
            );

        final url = _supabase.storage
            .from('seller-products')
            .getPublicUrl(path);

        await _supabase.from('furniture_images').insert({
          'furniture_id': furnitureId,
          'image_url': url,
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Product added successfully")),
      );

      Navigator.pop(context, true);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Add Product")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildTextField("Product Name", _nameController),
                    _buildTextField(
                      "Price",
                      _priceController,
                      keyboard: TextInputType.number,
                    ),
                    _buildDropdownCategory(),
                    _buildDropdownCondition(),

                    if (_condition == 'Old')
                      _buildTextField(
                        "Age",
                        _ageController,
                        keyboard: TextInputType.number,
                      ),

                    if (_condition == 'Old')
                      _buildTextField("Quality", _qualityController),

                    _buildTextField("Color", _colorController),

                    _buildTextField(
                      "Description",
                      _descriptionController,
                      maxLines: 3,
                    ),

                    _buildTextField(
                      "Stock Quantity",
                      _stockController,
                      keyboard: TextInputType.number,
                    ),

                    // Featured Toggle
                    SwitchListTile(
                      title: const Text("Mark as Featured"),
                      value: _isFeatured,
                      onChanged: (val) => setState(() => _isFeatured = val),
                    ),

                    const SizedBox(height: 16),
                    _buildImageSection(),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submitProduct,
                        child: const Text("Add Product"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType keyboard = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        maxLines: maxLines,

        // ✅ INPUT FORMATTERS
        inputFormatters: [
          if (label == "Price")
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          if (label == "Age" || label == "Stock Quantity")
            FilteringTextInputFormatter.digitsOnly,
          if (label == "Product Name" || label == "Color" || label == "Quality")
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
        ],

        // ✅ VALIDATION LOGIC
        validator: (value) {
          if (label == "Product Name" ||
              label == "Color" ||
              label == "Quality") {
            return _alphaValidator(value);
          } else if (label == "Price") {
            return _priceValidator(value);
          } else if (label == "Age" || label == "Stock Quantity") {
            return _intValidator(value);
          } else {
            return _required(value);
          }
        },

        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildDropdownCategory() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<model.Category>(
        value: _selectedCategory,
        items: _categories
            .map((cat) => DropdownMenuItem(value: cat, child: Text(cat.name)))
            .toList(),
        onChanged: (val) => setState(() => _selectedCategory = val),
        validator: (val) => val == null ? "Select category" : null,
        decoration: const InputDecoration(
          labelText: "Category",
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildDropdownCondition() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: _condition,
        items: const [
          DropdownMenuItem(value: 'New', child: Text("New")),
          DropdownMenuItem(value: 'Old', child: Text("Old")),
        ],
        onChanged: (val) => setState(() => _condition = val!),
        decoration: const InputDecoration(
          labelText: "Condition",
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ..._images.map(
          (file) => Stack(
            children: [
              FutureBuilder<Uint8List>(
                future: file.readAsBytes(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox(
                      height: 80,
                      width: 80,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return Image.memory(
                    snapshot.data!,
                    height: 80,
                    width: 80,
                    fit: BoxFit.cover,
                  );
                },
              ),
              Positioned(
                right: 0,
                child: GestureDetector(
                  onTap: () => setState(() => _images.remove(file)),
                  child: const Icon(Icons.close, color: Colors.red),
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: _showImageSourceDialog,
          child: Container(
            height: 80,
            width: 80,
            decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }
}
