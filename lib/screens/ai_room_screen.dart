// ignore_for_file: use_build_context_synchronously, avoid_print

import 'package:flutter/foundation.dart';
import 'dart:io' as io;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:roomloom/services/ai_sevice.dart';
import 'package:roomloom/widgets/furniture_card.dart';
import 'package:roomloom/screens/product_detail_screen.dart';
import 'package:roomloom/models/cart_item.dart';
import 'package:roomloom/services/cart_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AiRoomDesignScreen extends StatefulWidget {
  const AiRoomDesignScreen({super.key});

  @override
  State<AiRoomDesignScreen> createState() => _AiRoomDesignScreenState();
}

class _AiRoomDesignScreenState extends State<AiRoomDesignScreen> {
  XFile? _image;
  Uint8List? _imageBytes;
  final picker = ImagePicker();

  String? selectedFurniture;
  bool isLoading = false;

  List<Map<String, dynamic>> recommendations = [];
  bool noFit = false;
  String? fitMessage;
  String? debugSpace;
  String? debugRequested;
  String? debugHue;

  bool needsModeChoice = false;
  bool noInventory = false;
  bool alreadyPresent = false;
  List<String> detectedItems = [];
  List<String> pairingSuggestions = [];

  final List<String> furnitureTypes = [
    "Bed",
    "Sofa",
    "Dining Table",
    "Coffee Table",
    "Chair",
    "Office Chair",
    "Wardrobe",
    "Cupboard",
    "TV Unit",
    "Bookshelf",
    "Dressing Table",
    "Nightstand",
    "Study Desk",
    "Recliner",
    "Shoe Rack",
  ];

  /// 🔥 PICK IMAGE (Camera + Gallery)
  Future<void> pickImage(ImageSource source) async {
    final picked = await picker.pickImage(source: source);

    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _image = picked;
        _imageBytes = bytes;
        recommendations.clear();
        noFit = false;
        fitMessage = null;
        debugSpace = null;
        debugRequested = null;
        debugHue = null;
        needsModeChoice = false;
        noInventory = false;
        alreadyPresent = false;
        detectedItems = [];
        pairingSuggestions = [];
      });
    }
  }

  /// 🔥 IMAGE SOURCE SHEET
  void showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Select Image Source",
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),

              ListTile(
                leading: const Icon(Icons.photo),
                title: const Text("Gallery"),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.gallery);
                },
              ),

              ListTile(
                leading: const Icon(Icons.camera_alt),
                title: const Text("Camera"),
                onTap: () {
                  Navigator.pop(context);
                  pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> analyzeRoom({String mode = "default"}) async {
    if (_image == null || selectedFurniture == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select image & furniture type")),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final result = await AiService.analyzeRoom(
        imageFile: _image!,
        furnitureType: selectedFurniture!,
        mode: mode,
      );

      if (result == null) throw Exception("AI null response");

      final detected = (result["detected_items"] as List? ?? [])
          .map((e) => (e as Map)["type"]?.toString() ?? "")
          .where((s) => s.isNotEmpty)
          .toList();
      final pairing = (result["pairing_suggestions"] as List? ?? [])
          .map((e) => e.toString())
          .toList();

      setState(() {
        recommendations = List<Map<String, dynamic>>.from(
          result["recommendations"] ?? [],
        );
        noFit = (result["no_fit"] ?? false) == true;
        fitMessage = result["message"] as String?;
        debugSpace = result["space"] as String?;
        debugRequested = result["requested_furniture"] as String?;
        debugHue = result["hue_family"] as String?;
        needsModeChoice = (result["needs_mode_choice"] ?? false) == true;
        noInventory = (result["no_inventory"] ?? false) == true;
        alreadyPresent = (result["already_present"] ?? false) == true;
        detectedItems = detected;
        pairingSuggestions = pairing;
        isLoading = false;
      });
    } catch (e) {
      print("AI Screen Error: $e");

      setState(() => isLoading = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("AI failed safely handled")));
    }
  }

  String _summarySentence() {
    final spacePhrase = switch (debugSpace) {
      "small" => "a compact space",
      "medium" => "a medium-sized room",
      "large" => "a spacious room",
      _ => "your room",
    };
    final huePhrase = switch (debugHue) {
      "warm" => "warm tones",
      "cool" => "cool tones",
      "neutral" => "a neutral palette",
      _ => null,
    };
    final palette = huePhrase == null ? "" : " with $huePhrase";
    final item = debugRequested ?? "furniture";
    if (noFit) {
      return "We picked up $spacePhrase$palette — too tight for a $item, "
          "so we're showing pieces that will fit instead.";
    }
    return "We picked up $spacePhrase$palette. "
        "Here are $item options that suit it best.";
  }

  /// 🔥 IMAGE VIEW (WEB + MOBILE)
  Widget buildImageWidget() {
    if (_image == null) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.add_a_photo, size: 40),
          const SizedBox(height: 10),
          Text("Upload Room Image", style: GoogleFonts.poppins()),
        ],
      );
    }

    if (_imageBytes != null) {
      return Image.memory(_imageBytes!, fit: BoxFit.cover);
    }

    if (kIsWeb) {
      return Image.network(_image!.path, fit: BoxFit.cover);
    } else {
      return Image.file(io.File(_image!.path), fit: BoxFit.cover);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F1),

      appBar: AppBar(
        title: Text("AI Room Designer", style: GoogleFonts.poppins()),
        centerTitle: true,
        backgroundColor: const Color(0xFF5D4037),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// 🖼️ IMAGE CANVAS
            GestureDetector(
              onTap: showImageSourceDialog,
              child: Container(
                height: size.height * 0.25,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEFE7DC), Color(0xFFD7CCC8)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.brown.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: buildImageWidget(),
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// 🔽 DROPDOWN
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.brown.withOpacity(0.1),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedFurniture,
                  hint: const Text("Select Furniture Type"),
                  isExpanded: true,
                  items: furnitureTypes.map((type) {
                    return DropdownMenuItem(value: type, child: Text(type));
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedFurniture = value);
                  },
                ),
              ),
            ),

            const SizedBox(height: 20),

            /// 🔘 BUTTON
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: analyzeRoom,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6D4C41),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 5,
                ),
                child: Text(
                  "Analyze Room",
                  style: GoogleFonts.poppins(fontSize: 16),
                ),
              ),
            ),

            const SizedBox(height: 25),

            /// 🤖 LOADING (PREMIUM)
            if (isLoading)
              Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(
                    "AI is analyzing your room...",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                ],
              ),

            /// ✨ AI SUMMARY CARD
            if (!isLoading && debugSpace != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFF8E1), Color(0xFFF5EBD8)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE0CBA8)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: Color(0xFFB26A00),
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _summarySentence(),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: const Color(0xFF5D4037),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            /// 📭 NO INVENTORY (catalog has nothing for this type)
            if (!isLoading && noInventory)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F5F5),
                  border: Border.all(color: const Color(0xFFBDBDBD)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      color: Color(0xFF616161),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "No products available yet",
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF424242),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            fitMessage ??
                                "Our catalog doesn't have $debugRequested "
                                    "in stock yet. Try a different "
                                    "furniture type.",
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: const Color(0xFF616161),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            /// 🔁 ALREADY-PRESENT PROMPT (Replace / Complement)
            if (!isLoading &&
                (needsModeChoice ||
                    (alreadyPresent && recommendations.isEmpty)))
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F0FE),
                  border: Border.all(color: const Color(0xFF6D8CC4)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Color(0xFF3050A0),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "This room already has a $debugRequested.",
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1A2D5A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Replace it with a different one, or add a piece "
                      "that pairs with it?",
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: const Color(0xFF1A2D5A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.swap_horiz),
                            label: const Text("Replace"),
                            onPressed: () => analyzeRoom(mode: "replace"),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3050A0),
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text("Complement"),
                            onPressed: () => analyzeRoom(mode: "complement"),
                          ),
                        ),
                      ],
                    ),
                    if (pairingSuggestions.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        "Pairs well with: ${pairingSuggestions.join(", ")}",
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: const Color(0xFF3050A0),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

            /// 🪑 DETECTED-ITEMS CHIP STRIP
            if (!isLoading && detectedItems.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Text(
                      "AI detected in room:",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    ...detectedItems.map(
                      (t) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0E0E0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          t,
                          style: GoogleFonts.poppins(fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            /// ⚠️ NO-FIT BANNER
            if (!isLoading && noFit && fitMessage != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  border: Border.all(color: const Color(0xFFE0A96D)),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Color(0xFFB26A00),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        fitMessage!,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          color: const Color(0xFF5D4037),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            /// 🚫 EMPTY STATE (no fit AND nothing to recommend)
            if (!isLoading && noFit && recommendations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  "Try a wider photo of the room, or pick a smaller furniture type.",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(color: Colors.brown.shade400),
                ),
              ),

            /// 🛋️ RESULTS
            if (!isLoading && recommendations.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Top Recommendations",
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),

                  SizedBox(
                    height: 260,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: recommendations.length,
                      itemBuilder: (context, index) {
                        final item = recommendations[index];

                        return Container(
                          width: 220,
                          margin: const EdgeInsets.only(right: 12),

                          child: FurnitureCard(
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
                              final userId =
                                  Supabase.instance.client.auth.currentUser?.id;

                              if (userId == null) return;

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
                                  content: Text(
                                    "${item['name']} added to cart",
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
