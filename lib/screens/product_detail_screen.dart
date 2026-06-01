// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:photo_view/photo_view.dart';
import 'package:roomloom/models/cart_item.dart';
import 'package:roomloom/services/cart_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../models/furniture.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final supabase = Supabase.instance.client;
  Furniture? furniture; // initially null
  int _quantity = 1;
  bool _isLoading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args =
        ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;
    final furnitureId = args['id'] as int;
    fetchFurnitureDetails(furnitureId);
  }

  Future<void> fetchFurnitureDetails(int id) async {
    try {
      final data = await supabase
          .from('furniture')
          .select('*, furniture_images(*), public_profiles!seller_id(phone)')
          .eq('id', id)
          .maybeSingle();

      if (data != null) {
        final map = Map<String, dynamic>.from(data as Map);
        furniture = Furniture.fromJson(map);
        debugPrint('parsed imageUrls: ${furniture?.imageUrls}');
      }
    } catch (e, st) {
      debugPrint("Error fetching furniture details: $e\n$st");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> addToCart() async {
    if (furniture == null) return;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please login to add to cart")),
      );
      return;
    }

    final cartService = CartService(supabase: supabase);

    await cartService.addToCart(
      userId,
      CartItem(
        id: 0, // Supabase will generate ID
        furnitureId: furniture!.id,
        name: furniture!.name,
        price: furniture!.price,
        imageUrl: furniture!.imageUrl,
        quantity: _quantity,
      ),
    );

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("${furniture!.name} added to cart")));
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 600;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          furniture != null ? furniture!.name : 'Loading...',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: AppTheme.lightTheme.primaryColor,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : furniture == null
          ? const Center(child: Text('Furniture not found'))
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: isLargeScreen
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: buildImageCarousel()),
                        const SizedBox(width: 24),
                        Expanded(child: buildDetails()),
                      ],
                    )
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          buildImageCarousel(),
                          const SizedBox(height: 16),
                          buildDetails(),
                        ],
                      ),
                    ),
            ),
    );
  }

  Widget buildImageCarousel() {
    final images =
        furniture!.imageUrls != null && furniture!.imageUrls!.isNotEmpty
        ? furniture!.imageUrls!
        : (furniture!.imageUrl != null ? [furniture!.imageUrl!] : []);

    if (images.isEmpty) {
      return Container(
        height: 300,
        color: Colors.grey[300],
        child: const Center(child: Icon(Icons.image, size: 50)),
      );
    }

    return CarouselSlider.builder(
      itemCount: images.length,
      options: CarouselOptions(
        height: 280,
        viewportFraction: 1.0,
        enableInfiniteScroll: false,
        enlargeCenterPage: false,
      ),
      itemBuilder: (context, index, realIndex) {
        final imgUrl = images[index];

        return GestureDetector(
          onTap: () {
            // If image is not reachable, opening PhotoView could throw — guard it:
            if (imgUrl.isEmpty) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(furniture!.name)),
                  body: PhotoView(
                    imageProvider: NetworkImage(imgUrl),
                    errorBuilder: (c, e, st) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.broken_image, size: 64),
                          SizedBox(height: 8),
                          Text('Image not available'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: double.infinity,
              color: Colors.grey[300],
              child: Image.network(
                imgUrl,
                fit: BoxFit.fill,
                width: double.infinity,
                height: double.infinity,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return const SizedBox(
                    height: 350,
                    child: Center(child: CircularProgressIndicator()),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  // Show a fallback UI for this failed image
                  return Container(
                    height: 350,
                    color: Colors.grey[300],
                    child: const Center(
                      child: Icon(Icons.broken_image, size: 48),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildDetails() {
    final int stock = furniture!.stock;
    final isCustomerItem = furniture!.uploadedByRole == 'customer';
    final phone = furniture!.phone;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          furniture!.name,
          style: GoogleFonts.playfairDisplay(
            fontWeight: FontWeight.bold,
            fontSize: 26,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          "Rs. ${furniture!.price.toStringAsFixed(2)}",
          style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        if (!isCustomerItem)
          Text(
            stock > 0 ? "In stock: $stock Items" : "Out of stock",
            style: TextStyle(
              color: stock > 0 ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            if (furniture!.condition != null)
              Chip(
                label: Text(furniture!.condition!),
                backgroundColor: Colors.grey[200],
              ),
            if (furniture!.age != null)
              Chip(
                label: Text("Age: ${furniture!.age} years"),
                backgroundColor: Colors.grey[200],
              ),
            if (furniture!.quality != null)
              Chip(
                label: Text(furniture!.quality!),
                backgroundColor: Colors.grey[200],
              ),
            if (furniture!.color != null)
              Chip(
                label: Text("Color: ${furniture!.color!}"),
                backgroundColor: Colors.grey[200],
              ),
          ],
        ),
        const SizedBox(height: 20),

        // Description Section
        Text(
          "Description",
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          furniture!.description,
          textAlign: TextAlign.justify,
          style: GoogleFonts.poppins(fontSize: 16, height: 1.5),
        ),
        const SizedBox(height: 10),
        if (!isCustomerItem)
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        if (_quantity > 1) setState(() => _quantity--);
                      },
                      icon: const Icon(Icons.remove),
                    ),
                    Text(
                      _quantity.toString(),
                      style: GoogleFonts.poppins(fontSize: 16),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _quantity++),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: isCustomerItem
                ? () async {
                    if (phone != null && phone.isNotEmpty) {
                      final Uri url = Uri.parse("tel:$phone");
                      await launchUrl(url);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Phone number not available"),
                        ),
                      );
                    }
                  }
                : (stock > 0 ? addToCart : null),
            icon: const Icon(Icons.add_shopping_cart),
            label: Text(isCustomerItem ? "Contact Seller" : "Add to Cart"),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
