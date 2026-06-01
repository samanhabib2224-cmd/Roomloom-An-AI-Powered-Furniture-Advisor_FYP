// ignore_for_file: prefer_final_fields

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';

class CustomerAddOldFurnitureScreen extends StatefulWidget {
  const CustomerAddOldFurnitureScreen({super.key});

  @override
  State<CustomerAddOldFurnitureScreen> createState() =>
      _CustomerAddOldFurnitureScreenState();
}

class _CustomerAddOldFurnitureScreenState
    extends State<CustomerAddOldFurnitureScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;

  final _name = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  final _color = TextEditingController();
  final _age = TextEditingController();
  final _phone = TextEditingController();

  List<XFile> _images = [];
  bool _loading = false;

  // 🔥 Categories from DB
  List<Map<String, dynamic>> _categories = [];
  int? _selectedCategoryId;

  String _quality = "Good";

  final List<String> qualities = [
    "Excellent",
    "Good",
    "Fair",
    "Satisfactory",
    "Poor",
  ];

  // ================= INIT =================

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final data = await _supabase.from('categories').select();

    if (mounted) {
      setState(() {
        _categories = List<Map<String, dynamic>>.from(data);
        if (_categories.isNotEmpty) {
          _selectedCategoryId = _categories.first['id'];
        }
      });
    }
  }

  // ================= IMAGE PICK =================

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final files = await picker.pickMultiImage(imageQuality: 80);

    if (files.isNotEmpty) {
      setState(() => _images.addAll(files));
    }
  }

  // ================= VALIDATION =================

  String? _required(String? value) {
    if (value == null || value.isEmpty) return "Required field";
    return null;
  }

  String? _priceValidator(String? value) {
    if (value == null || value.trim().isEmpty) return "Price is required";

    final price = double.tryParse(value);
    if (price == null) return "Enter valid price";

    if (price <= 0) return "Price must be greater than 0";

    return null;
  }

  String? _phoneValidator(String? value) {
    if (value == null || value.trim().isEmpty) return "Phone is required";

    if (!RegExp(r'^[0-9]{10,13}$').hasMatch(value)) {
      return "Enter valid phone number";
    }

    return null;
  }

  String? _intNumber(String? value) {
    if (value == null || value.isEmpty) return "Required field";
    if (int.tryParse(value) == null) return "Enter valid number";
    return null;
  }

  String? _alphaValidator(String? value) {
    if (value == null || value.trim().isEmpty) return "Required field";

    if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(value.trim())) {
      return "Only alphabets allowed";
    }

    return null;
  }
  // ================= SUBMIT =================

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_images.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please add images")));
      return;
    }

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Select category")));
      return;
    }

    setState(() => _loading = true);

    try {
      final user = _supabase.auth.currentUser!;
      final userId = user.id;

      // ✅ Save phone in profiles table
      await _supabase
          .from('profiles')
          .update({'phone': _phone.text.trim()})
          .eq('id', userId);

      final profile = await _supabase
          .from('profiles')
          .select('role, phone')
          .eq('id', userId)
          .single();

      // ✅ Only customer allowed
      if (profile['role'] != 'customer') {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Only customers can sell old furniture"),
            ),
          );
          setState(() => _loading = false);
        }
        return;
      }

      // ✅ Insert furniture (NO phone here)
      final inserted = await _supabase
          .from('furniture')
          .insert({
            'name': _name.text.trim(),
            'price': double.parse(_price.text),
            'description': _description.text.trim(),
            'color': _color.text.trim(),
            'age': int.tryParse(_age.text),
            'category_id': _selectedCategoryId,
            'quality': _quality,
            'condition': 'Old',
            'seller_id': userId,
            'is_featured': false,
          })
          .select()
          .single();

      final furnitureId = inserted['id'];

      // ✅ Upload images
      for (var img in _images) {
        final bytes = await img.readAsBytes();
        final fileName = "${DateTime.now().millisecondsSinceEpoch}_${img.name}";
        final path = "$userId/$fileName";

        await _supabase.storage
            .from('seller-products')
            .uploadBinary(path, bytes);

        final url = _supabase.storage
            .from('seller-products')
            .getPublicUrl(path);

        await _supabase.from('furniture_images').insert({
          'furniture_id': furnitureId,
          'image_url': url,
        });
      }

      // ✅ SUCCESS MESSAGE
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Product submitted successfully")),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Error: $e");
    }

    if (mounted) setState(() => _loading = false);
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Sell Old Furniture")),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildField("Name", _name),
                    _buildField("Price", _price, validator: _priceValidator),
                    _buildField("Color", _color),
                    _buildField("Age", _age, isInt: true),
                    _buildField("Phone", _phone, validator: _phoneValidator),
                    _buildField("Description", _description, maxLines: 3),

                    const SizedBox(height: 12),

                    // 🔥 CATEGORY DROPDOWN FROM DB
                    _buildCategoryDropdown(),

                    const SizedBox(height: 12),

                    _buildDropdown(
                      "Quality",
                      _quality,
                      qualities,
                      (val) => setState(() => _quality = val!),
                    ),

                    const SizedBox(height: 20),

                    _buildImagePicker(),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _submit,
                        child: const Text("Submit"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  // ================= FIELD =================
  Widget _buildField(
    String label,
    TextEditingController controller, {
    String? Function(String?)? validator,
    bool isInt = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,

        keyboardType: label == "Price" || label == "Phone" || isInt
            ? TextInputType.number
            : TextInputType.text,

        // ✅ INPUT FORMATTERS
        inputFormatters: [
          if (label == "Price")
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          if (label == "Phone" || isInt) FilteringTextInputFormatter.digitsOnly,
          if (label == "Name" || label == "Color")
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
        ],

        // ✅ VALIDATOR LOGIC
        validator:
            validator ??
            (label == "Name" || label == "Color"
                ? _alphaValidator
                : isInt
                ? _intNumber
                : _required),

        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
  // ================= CATEGORY DROPDOWN =================

  Widget _buildCategoryDropdown() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<int>(
        value: _selectedCategoryId,
        items: _categories
            .map(
              (cat) => DropdownMenuItem<int>(
                value: cat['id'],
                child: Text(cat['name']),
              ),
            )
            .toList(),
        onChanged: (val) => setState(() => _selectedCategoryId = val),
        decoration: const InputDecoration(
          labelText: "Category",
          border: OutlineInputBorder(),
        ),
      ),
    );
  }

  // ================= DROPDOWN =================

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: value,
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  // ================= IMAGE PICKER =================

  Widget _buildImagePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Images", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ..._images.map((file) {
              return Stack(
                children: [
                  FutureBuilder<Uint8List>(
                    future: file.readAsBytes(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return Container(
                          height: 130,
                          width: 130,
                          color: Colors.grey[300],
                        );
                      }
                      return Container(
                        height: 120,
                        width: 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          image: DecorationImage(
                            image: MemoryImage(snapshot.data!),
                            fit: BoxFit.cover,
                          ),
                        ),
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
              );
            }),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 120,
                width: 120,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.add),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
