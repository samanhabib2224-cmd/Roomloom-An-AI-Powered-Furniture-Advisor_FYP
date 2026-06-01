// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:roomloom/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  final service = SupabaseService();
  final supabase = Supabase.instance.client;

  Map<String, dynamic>? data;
  Map<String, String> signedUrls = {};
  Map<String, dynamic>? admin;

  bool loading = true;
  bool isEdit = false;

  final storeName = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  final phone = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadData();
  }

  static const List<String> pakistanCities = [
    "karachi",
    "lahore",
    "islamabad",
    "rawalpindi",
    "faisalabad",
    "multan",
    "peshawar",
    "quetta",
    "sialkot",
    "gujranwala",
    "hyderabad",
    "bahawalpur",
    "sargodha",
  ];

  // Required
  String? _required(String? v) {
    if (v == null || v.trim().isEmpty) return "Required field";
    return null;
  }

  // Alphabets only
  String? _alpha(String? v) {
    if (v == null || v.trim().isEmpty) return "Required field";
    if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(v.trim())) {
      return "Only alphabets allowed";
    }
    return null;
  }

  // Phone (Pakistan format safe)
  String? _phone(String? v) {
    if (v == null || v.trim().isEmpty) return "Phone required";
    if (!RegExp(r'^[0-9]{10,13}$').hasMatch(v.trim())) {
      return "Enter valid phone number";
    }
    return null;
  }

  // City validation (ONLY Pakistan cities)
  String? _cityValidator(String? v) {
    if (v == null || v.trim().isEmpty) return "City required";

    final city = v.trim().toLowerCase();

    if (!pakistanCities.contains(city)) {
      return "Only Pakistan cities allowed";
    }

    return null;
  }

  Future<void> loadData() async {
    final user = supabase.auth.currentUser!;
    final res = await service.fetchFullProfile(user.id);
    data = {...res, ...res['profiles']};

    storeName.text = data!['store_name'];
    address.text = data!['store_address'];
    city.text = data!['city'];
    phone.text = data!['phone'] ?? '';

    signedUrls = await service.getSignedUrls(data!);

    // Static admin info
    admin = {
      'name': 'Samman     Areeba',
      'email': 'saman.habib2224@gmail.com',
      'phone': '+92 349 7854435',
    };

    setState(() => loading = false);
  }

  Future<void> update() async {
    final user = supabase.auth.currentUser!;
    await service.updateSellerProfile(
      userId: user.id,
      storeName: storeName.text,
      storeAddress: address.text,
      city: city.text,
    );
    String oldCity = data!['city']?.toString().toLowerCase() ?? '';
    String newCity = city.text.trim().toLowerCase();

    // ❌ prevent moving to different city
    if (oldCity.isNotEmpty && oldCity != newCity) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("You cannot change your city once set")),
      );
      setState(() => isEdit = false);
      return;
    }
    await service.updatePhone(userId: user.id, phone: phone.text);
    await loadData();
    setState(() => isEdit = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Updated Successfully")));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).primaryColor;
    final secondary = Theme.of(context).colorScheme.secondary;

    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Seller Profile"),
        backgroundColor: theme,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _headerCard(theme, secondary),
            _storeCard(),
            _contactCard(),
            _documentsCard(),
            _supportCard(theme),
            const SizedBox(height: 16),
            _actionButton(theme),
          ],
        ),
      ),
    );
  }

  // ------------------- HEADER -------------------
  Widget _headerCard(Color primary, Color secondary) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [primary, secondary]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.white,
            backgroundImage: signedUrls['store_photo'] != null
                ? NetworkImage(signedUrls['store_photo']!)
                : null,
            child: signedUrls['store_photo'] == null
                ? const Icon(Icons.store, size: 40, color: Colors.orange)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  storeName.text,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data!['name'] ?? '-',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade600,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text(
                        "VERIFIED SELLER",
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ------------------- STORE CARD -------------------
  Widget _storeCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Store Information",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                _field(Icons.store, storeName),
                _field(Icons.location_on, address),
                _field(Icons.location_city, city),
              ],
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () {
              if (signedUrls['store_photo'] == null) return;
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      _ZoomableImage(url: signedUrls['store_photo']!),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 200,
                height: 150,
                color: Colors.grey.shade200,
                child: signedUrls['store_photo'] != null
                    ? Image.network(
                        signedUrls['store_photo']!,
                        fit: BoxFit.cover,
                      )
                    : const Icon(Icons.store, color: Colors.grey, size: 40),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------- CONTACT CARD -------------------
  Widget _contactCard() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Contact Information",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          _display(Icons.email, data!['email'] ?? '-'),
          _field(Icons.phone, phone),
        ],
      ),
    );
  }

  // ------------------- DOCUMENTS -------------------
  Widget _documentsCard() {
    List<String?> urls = [
      signedUrls['cnic_front'],
      signedUrls['cnic_back'],
      signedUrls['trade_license'],
    ];
    List<String> titles = ["CNIC Front", "CNIC Back", "License"];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Documents",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 140,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: urls.length,
              itemBuilder: (_, i) {
                return Column(
                  children: [
                    Text(
                      titles[i],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () {
                        if (urls[i] == null) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _DocumentGallery(
                              urls: urls.whereType<String>().toList(),
                              initialIndex: i,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        width: 120,
                        height: 100,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey.shade200,
                          image: urls[i] != null
                              ? DecorationImage(
                                  image: NetworkImage(urls[i]!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: urls[i] == null
                            ? const Icon(
                                Icons.insert_drive_file,
                                size: 40,
                                color: Colors.grey,
                              )
                            : null,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ------------------- HELP CARD -------------------
  Widget _supportCard(Color theme) {
    return GestureDetector(
      onTap: () async {
        final email = admin!['email'];
        final phone = admin!['phone'];
        final mailUri = Uri.parse('mailto:$email');
        final telUri = Uri.parse('tel:$phone');

        showModalBottomSheet(
          context: context,
          builder: (_) {
            return SizedBox(
              height: 120,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.email),
                    title: Text(email),
                    onTap: () => launchUrl(mailUri),
                  ),
                  ListTile(
                    leading: const Icon(Icons.phone),
                    title: Text(phone),
                    onTap: () => launchUrl(telUri),
                  ),
                ],
              ),
            );
          },
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [theme, theme.withOpacity(0.7)]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Need Help?\nContact Admin for Support and Assistance\n click the Email-id or Phone-No to contact",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Admin: ${admin!['name']}",
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              "Email: ${admin!['email']}",
              style: const TextStyle(color: Colors.white),
            ),
            Text(
              "Phone: ${admin!['phone']}",
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton(Color theme) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: theme,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 6,
        ),
        onPressed: () {
          if (isEdit) {
            update();
          } else {
            setState(() => isEdit = true);
          }
        },
        child: Text(
          isEdit ? "Save Changes" : "Edit Profile",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  // Widget _field(IconData icon, TextEditingController c) => Padding(
  //   padding: const EdgeInsets.only(bottom: 12),
  //   child: Row(
  //     children: [
  //       Icon(icon, color: Theme.of(context).primaryColor),
  //       const SizedBox(width: 12),
  //       Expanded(
  //         child: isEdit
  //             ? Container(
  //                 decoration: BoxDecoration(
  //                   border: Border.all(color: Theme.of(context).primaryColor),
  //                   borderRadius: BorderRadius.circular(8),
  //                   color: Colors.white,
  //                   boxShadow: [
  //                     BoxShadow(
  //                       color: Colors.grey.shade100,
  //                       blurRadius: 4,
  //                       offset: const Offset(0, 2),
  //                     ),
  //                   ],
  //                 ),
  //                 child: TextField(
  //                   controller: c,
  //                   decoration: const InputDecoration(
  //                     border: InputBorder.none,
  //                     contentPadding: EdgeInsets.all(8),
  //                   ),
  //                 ),
  //               )
  //             : Text(c.text, style: const TextStyle(fontSize: 14)),
  //       ),
  //     ],
  //   ),
  // );
  Widget _field(IconData icon, TextEditingController c) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor),
        const SizedBox(width: 12),
        Expanded(
          child: isEdit
              ? TextFormField(
                  controller: c,

                  // ✅ INPUT FORMATTERS
                  inputFormatters: [
                    if (icon == Icons.phone)
                      FilteringTextInputFormatter.digitsOnly,
                    if (icon == Icons.location_city)
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
                  ],

                  // ✅ VALIDATION
                  validator: (value) {
                    if (icon == Icons.store) {
                      return _alpha(value);
                    } else if (icon == Icons.location_city) {
                      return _cityValidator(value);
                    } else if (icon == Icons.phone) {
                      return _phone(value);
                    } else {
                      return _required(value);
                    }
                  },

                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.all(8),
                  ),
                )
              : Text(c.text, style: const TextStyle(fontSize: 14)),
        ),
      ],
    ),
  );

  Widget _display(IconData icon, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Icon(icon, color: Theme.of(context).primaryColor),
        const SizedBox(width: 12),
        Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
      ],
    ),
  );
}

// ------------------- ZOOMABLE STORE IMAGE -------------------
class _ZoomableImage extends StatelessWidget {
  final String url;
  const _ZoomableImage({required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Center(
          child: InteractiveViewer(
            child: Image.network(url, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}

// ------------------- DOCUMENT GALLERY -------------------
class _DocumentGallery extends StatefulWidget {
  final List<String> urls;
  final int initialIndex;
  const _DocumentGallery({required this.urls, required this.initialIndex});

  @override
  State<_DocumentGallery> createState() => _DocumentGalleryState();
}

class _DocumentGalleryState extends State<_DocumentGallery> {
  late PageController controller;

  @override
  void initState() {
    super.initState();
    controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: controller,
        itemCount: widget.urls.length,
        itemBuilder: (_, index) {
          return GestureDetector(
            onTap: () => Navigator.pop(context),
            child: InteractiveViewer(
              child: Image.network(widget.urls[index], fit: BoxFit.contain),
            ),
          );
        },
      ),
    );
  }
}
