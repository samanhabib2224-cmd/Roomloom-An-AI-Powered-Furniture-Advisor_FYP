// ignore_for_file: prefer_const_constructors, deprecated_member_use, unused_element, use_build_context_synchronously, unused_import

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/models/cart_item.dart';
import 'package:roomloom/models/furniture.dart';
import 'package:roomloom/models/profile.dart';
import 'package:roomloom/providers/auth_provider.dart';
import 'package:roomloom/screens/auth/signin_screen.dart';
import 'package:roomloom/screens/category_screen.dart';
import 'package:roomloom/screens/customer/customer_add_old_furniture_screen.dart';
import 'package:roomloom/screens/customer/my_cart_screen.dart';
import 'package:roomloom/screens/customer/my_orders_screen.dart';
import 'package:roomloom/screens/customer/profile_screen.dart';
import 'package:roomloom/providers/profile_provider.dart';
import 'package:roomloom/screens/product_detail_screen.dart';
import 'package:roomloom/services/cart_service.dart';
import 'package:roomloom/services/supabase_service.dart';
import 'package:roomloom/widgets/furniture_card.dart';
import 'package:roomloom/widgets/notification_bell.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _refreshTimer;
  List<Furniture> featuredProducts = [];
  bool isLoadingProducts = true;
  int _offset = 0;

  final List<String> sliderImages = [
    'assets/images/products/product5.jpg',
    'assets/images/products/product6.jpg',
    'assets/images/products/product7.jpg',
    'assets/images/products/product8.jpg',
  ];

  final List<Map<String, dynamic>> categories = [
    {'image': 'assets/images/categories/bedroom.png', 'label': 'Bedroom'},
    {
      'image': 'assets/images/categories/living_room.png',
      'label': 'Living Room',
    },
    {'image': 'assets/images/categories/guest_room.png', 'label': 'Guest Room'},
    {'image': 'assets/images/categories/office.png', 'label': 'Office'},
  ];
  Future<void> _loadFeaturedProducts() async {
    try {
      final products = await SupabaseService().fetchFeaturedFurniture(_offset);

      if (!mounted) return;

      setState(() {
        featuredProducts = products;
        isLoadingProducts = false;
      });
    } catch (e) {
      debugPrint("Error loading products: $e");
    }
  }

  Future<void> _loadFeaturedProductsSilently() async {
    try {
      final products = await SupabaseService().fetchFeaturedFurniture(_offset);

      if (!mounted) return;

      setState(() {
        featuredProducts = products;
      });
    } catch (e) {
      debugPrint("Silent refresh error: $e");
    }
  }

  @override
  void initState() {
    super.initState();

    _loadFeaturedProducts();

    _refreshTimer = Timer.periodic(const Duration(seconds: 15), (timer) async {
      _offset++;
      await _loadFeaturedProductsSilently();
    });
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;
    final profileProvider = Provider.of<ProfileProvider>(
      context,
    ); //for profile image
    final profile = profileProvider.profile; //for profile image

    return Scaffold(
      backgroundColor: const Color(0xFFF9F6F1),
      drawer: _buildDrawer(profile),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCarousel(screenHeight),
            const SizedBox(height: 20),
            _buildCategories(screenWidth),
            const SizedBox(height: 20),
            _buildFeaturedProducts(screenHeight, screenWidth),
          ],
        ),
      ),
    );
  }

  Drawer _buildDrawer(Profile? profile) {
    //it is used for dynamic profile image and username of account holder
    Widget avatarWidget(String? imageData, double radius) {
      if (imageData == null || imageData.isEmpty) {
        return CircleAvatar(
          radius: radius,
          backgroundImage: const AssetImage('assets/images/default_user.png'),
        );
      }
      if (imageData.startsWith('http')) {
        return CircleAvatar(
          radius: radius,
          backgroundImage: NetworkImage(imageData),
        );
      }
      try {
        final raw = imageData.contains(',')
            ? imageData.split(',').last
            : imageData;
        final bytes = base64Decode(raw);
        return CircleAvatar(
          radius: radius,
          backgroundImage: MemoryImage(bytes),
        );
      } catch (e) {
        return CircleAvatar(
          radius: radius,
          backgroundImage: const AssetImage('assets/images/default_user.png'),
        );
      }
    } //its logic ends here

    return Drawer(
      backgroundColor: const Color(0xFFF9F6F1),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF5D4037)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                avatarWidget(profile?.profileImage, 35),
                const SizedBox(height: 10),
                Text(
                  profile?.name ?? "Username",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          _buildDrawerItem(
            Icons.person_2_outlined,
            "Profile",
            onTap: () {
              final auth = Provider.of<AuthProvider>(context, listen: false);

              if (!auth.isLoggedIn) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SignInScreen()),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ProfileScreen()),
              );
            },
          ),
          _buildDrawerItem(
            Icons.shopping_cart_outlined,
            "My-Cart",
            onTap: () {
              final auth = Provider.of<AuthProvider>(context, listen: false);

              if (!auth.isLoggedIn) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SignInScreen()),
                );
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CartScreen()),
              );
            },
          ),
          _buildDrawerItem(
            Icons.receipt_long_outlined,
            "My-Orders",
            onTap: () {
              final auth = Provider.of<AuthProvider>(context, listen: false);

              if (!auth.isLoggedIn) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SignInScreen()),
                );
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => MyOrdersScreen()),
              );
            },
          ),
          _buildDrawerItem(
            Icons.sell,
            "Sell My Furniture",
            onTap: () {
              final auth = Provider.of<AuthProvider>(context, listen: false);

              if (!auth.isLoggedIn) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SignInScreen()),
                );
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CustomerAddOldFurnitureScreen(),
                ),
              );
            },
          ),
          Divider(color: Colors.brown.shade200, indent: 15, endIndent: 15),
          _buildDrawerItem(
            Icons.logout,
            "Logout",
            color: Colors.red.shade700,
            onTap: () async {
              final authProvider = Provider.of<AuthProvider>(
                context,
                listen: false,
              );
              await authProvider.signOut(context);
              if (!mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const SignInScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  /// 🏠 AppBar
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF5D4037),
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "RoomLoom",
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 20,
            ),
          ),
          Text(
            "AI Powered Furniture Advisor",
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
      actions: [
        // 🔐 Login / Logout Icon
        Consumer<AuthProvider>(
          builder: (context, authProvider, _) {
            return IconButton(
              icon: Icon(
                authProvider.isLoggedIn ? Icons.logout : Icons.login,
                color: Colors.white,
              ),
              onPressed: () async {
                if (authProvider.isLoggedIn) {
                  _showLogoutDialog(context, authProvider);
                } else {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SignInScreen()),
                  );
                }
              },
            );
          },
        ),

        // 🔔 Notification Bell
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: NotificationBell(color: Colors.white),
        ),
      ],
    );
  }

  //logout dialog for appbar
  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: const Color(0xFFF9F6F1),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.logout_rounded,
                  size: 50,
                  color: const Color(0xFF5D4037),
                ),
                const SizedBox(height: 15),

                Text(
                  "Logout Account?",
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4E342E),
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  "Do you really want to logout your account?",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: Colors.grey[700],
                  ),
                ),

                const SizedBox(height: 25),

                Row(
                  children: [
                    // ❌ Cancel Button
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF5D4037)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: Text(
                          "Cancel",
                          style: GoogleFonts.poppins(
                            color: const Color(0xFF5D4037),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // 🔴 Logout Button
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5D4037),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          Navigator.pop(context); // close dialog
                          await authProvider.signOut(context);

                          if (!context.mounted) return;

                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const SignInScreen(),
                            ),
                            (route) => false,
                          );
                        },
                        child: Text(
                          "Logout",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 🖼️ Carousel
  Widget _buildCarousel(double screenHeight) {
    return CarouselSlider(
      options: CarouselOptions(
        height: screenHeight * 0.25,
        autoPlay: true,
        enlargeCenterPage: true,
        viewportFraction: 0.9,
      ),
      items: sliderImages.map((image) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(image, fit: BoxFit.cover),
              Positioned(
                bottom: 15,
                left: 15,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "New Arrivals in Furniture",
                    style: GoogleFonts.poppins(
                      color: const Color(0xFF5D4037),
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  /// 🛋️ Categories
  Widget _buildCategories(double screenWidth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Categories",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF4E342E),
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          itemCount: categories.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: screenWidth > 600 ? 4 : 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            return InkWell(
              onTap: () {
                final catName =
                    categories[index]['label']?.toString() ?? 'Category';
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        CategoryFurnitureScreen(categoryName: catName),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE7DC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.asset(
                          categories[index]['image'],
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      categories[index]['label'],
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: const Color(0xFF4E342E),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeaturedProducts(double screenHeight, double screenWidth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Recommended for you",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF4E342E),
          ),
        ),

        const SizedBox(height: 10),

        // 🔄 First Loading
        if (isLoadingProducts)
          SizedBox(
            height: screenHeight * 0.3,
            child: const Center(child: CircularProgressIndicator()),
          )
        // ❌ Empty
        else if (featuredProducts.isEmpty)
          const Text("No featured products available")
        // ✅ Products
        else
          SizedBox(
            height: 260,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              itemCount: featuredProducts.length,
              itemBuilder: (context, index) {
                final item = featuredProducts[index];

                return Container(
                  width: 220,
                  margin: const EdgeInsets.only(right: 12),

                  child: FurnitureCard(
                    item: {
                      'image_url': item.imageUrl,
                      'name': item.name,
                      'price': item.price,
                      'stock': item.stock,
                      'categories': {'name': item.categoryName ?? ''},
                    },

                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(),
                          settings: RouteSettings(arguments: {'id': item.id}),
                        ),
                      );
                    },

                    onAddToCart: () async {
                      final int stock = item.stock;

                      if (stock <= 0) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Out of stock")),
                        );
                        return;
                      }

                      final userId =
                          Supabase.instance.client.auth.currentUser?.id;

                      if (userId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Please login first")),
                        );
                        return;
                      }

                      final cartService = CartService(
                        supabase: Supabase.instance.client,
                      );

                      await cartService.addToCart(
                        userId,
                        CartItem(
                          id: 0,
                          furnitureId: item.id,
                          name: item.name,
                          price: item.price,
                          imageUrl: item.imageUrl,
                          quantity: 1,
                        ),
                      );

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text("${item.name} added to cart")),
                      );
                    },
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildDrawerItem(
    IconData icon,
    String text, {
    Color? color,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? const Color(0xFF5D4037)),
      title: Text(
        text,
        style: GoogleFonts.poppins(
          color: color ?? const Color(0xFF4E342E),
          fontSize: 15,
        ),
      ),
      onTap: onTap,
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
