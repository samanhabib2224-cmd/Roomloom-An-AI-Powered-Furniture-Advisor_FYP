// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart';

class CustomerEditOldFurnitureScreen extends StatefulWidget {
  final int furnitureId;

  const CustomerEditOldFurnitureScreen({super.key, required this.furnitureId});

  @override
  State<CustomerEditOldFurnitureScreen> createState() =>
      _CustomerEditOldFurnitureScreenState();
}

class _CustomerEditOldFurnitureScreenState
    extends State<CustomerEditOldFurnitureScreen> {
  final _formKey = GlobalKey<FormState>();
  final supabase = Supabase.instance.client;

  late TextEditingController _name;
  late TextEditingController _price;
  late TextEditingController _description;
  late TextEditingController _color;
  late TextEditingController _age;

  bool _loading = true;

  bool isOwner = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _price = TextEditingController();
    _description = TextEditingController();
    _color = TextEditingController();
    _age = TextEditingController();

    fetchFurniture();
  }

  // 🔥 FETCH FRESH DATA (MAIN FIX)
  Future<void> fetchFurniture() async {
    final data = await supabase
        .from('furniture')
        .select('''*, public_profiles!seller_id(phone)''')
        .eq('id', widget.furnitureId)
        .single();

    final userId = supabase.auth.currentUser?.id;

    setState(() {
      _name.text = (data['name'] ?? '').toString();
      _price.text = (data['price'] ?? '').toString();
      _description.text = (data['description'] ?? '').toString();
      _color.text = (data['color'] ?? '').toString();
      _age.text = (data['age'] ?? '').toString();

      isOwner = data['seller_id'] == userId;

      _loading = false;
    });
  }

  // ================= UPDATE =================
  Future<void> _updateFurniture() async {
    if (!isOwner) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      await supabase
          .from('furniture')
          .update({
            'name': _name.text.trim(),
            'price': double.tryParse(_price.text) ?? 0,
            'description': _description.text.trim(),
            'color': _color.text.trim(),
            'age': int.tryParse(_age.text),
          })
          .eq('id', widget.furnitureId);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Updated successfully")));
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("UPDATE ERROR: $e");
    }

    setState(() => _loading = false);
  }

  // ================= MARK SOLD =================
  Future<void> _markAsSold() async {
    if (!isOwner) return;

    setState(() => _loading = true);

    try {
      await supabase
          .from('furniture')
          .update({
            'is_sold': true, // ✅ ONLY THIS
          })
          .eq('id', widget.furnitureId);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Marked as Sold")));
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("SOLD ERROR: $e");
    }

    setState(() => _loading = false);
  }

  //======================== VALIDATOR========================
  // ✅ Required
  String? _required(String? value) {
    if (value == null || value.trim().isEmpty) return "Required field";
    return null;
  }

  // ✅ Alphabets only (Name, Color)
  String? _alphaValidator(String? value) {
    if (value == null || value.trim().isEmpty) return "Required field";

    if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(value.trim())) {
      return "Only alphabets allowed";
    }
    return null;
  }

  // ✅ Price (> 0)
  String? _priceValidator(String? value) {
    if (value == null || value.trim().isEmpty) return "Price is required";

    final price = double.tryParse(value);
    if (price == null) return "Enter valid price";

    if (price <= 0) return "Price must be greater than 0";

    return null;
  }

  // ✅ Integer non-negative (Age)
  String? _intValidator(String? value) {
    if (value == null || value.trim().isEmpty) return "Required field";

    final num = int.tryParse(value);
    if (num == null) return "Enter valid number";

    if (num < 0) return "Cannot be negative";

    return null;
  }

  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Furniture"),
        backgroundColor: Colors.brown,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _field("Name", _name),
                    _field("Price", _price, keyboard: TextInputType.number),
                    _field("Color", _color),
                    _field("Age", _age, keyboard: TextInputType.number),
                    _field("Description", _description, maxLines: 3),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isOwner ? _updateFurniture : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.brown,
                        ),
                        child: const Text("Update"),
                      ),
                    ),

                    const SizedBox(height: 10),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isOwner ? _markAsSold : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        child: const Text("Mark as Sold"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _field(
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
          if (label == "Age") FilteringTextInputFormatter.digitsOnly,
          if (label == "Name" || label == "Color")
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
        ],

        // ✅ VALIDATORS
        validator: (v) {
          if (label == "Name" || label == "Color") {
            return _alphaValidator(v);
          } else if (label == "Price") {
            return _priceValidator(v);
          } else if (label == "Age") {
            return _intValidator(v);
          } else {
            return _required(v);
          }
        },

        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
