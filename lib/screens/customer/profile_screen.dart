// ignore_for_file: use_build_context_synchronously

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:roomloom/providers/profile_provider.dart';
import 'package:roomloom/providers/address_provider.dart';
import 'package:roomloom/screens/customer/add_edit_address_screen.dart';
import 'package:roomloom/screens/customer/address_list_screen.dart';
import 'package:roomloom/models/profile.dart';
import 'package:roomloom/models/address.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _isUploading = false;
  bool _isLoadingData = true;
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final profileProvider = Provider.of<ProfileProvider>(
        context,
        listen: false,
      );

      await Future.wait([
        profileProvider.fetchProfile(),
        Provider.of<AddressProvider>(context, listen: false).fetchAddresses(),
      ]);

      if (mounted) {
        setState(() => _isLoadingData = false);
      }
    });
  }

  Future<void> _pickAndUploadAvatar() async {
    final profileProvider = Provider.of<ProfileProvider>(
      context,
      listen: false,
    );

    final XFile? picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
      maxWidth: 1200,
    );
    if (picked == null) return;

    setState(() => _isUploading = true);

    try {
      // On web and mobile, XFile.readAsBytes() works and returns Uint8List.
      final bytes = await picked.readAsBytes();
      final name = picked.name.isNotEmpty
          ? picked.name
          : 'avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final ok = await profileProvider.uploadProfileImageBytes(bytes, name);

      if (!ok) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Failed to upload image')));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile image updated')));
      }
    } catch (e, st) {
      debugPrint('pick/upload avatar error: $e\n$st');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Error processing image')));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _removeImage() async {
    final profileProvider = Provider.of<ProfileProvider>(
      context,
      listen: false,
    );

    final ok = await profileProvider.removeProfileImage();
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to remove image')));
    }
  }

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
      return CircleAvatar(radius: radius, backgroundImage: MemoryImage(bytes));
    } catch (_) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: const AssetImage('assets/images/default_user.png'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileProvider = Provider.of<ProfileProvider>(context);
    final addressProvider = Provider.of<AddressProvider>(context);

    if (_isLoadingData) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final Profile? profile = profileProvider.profile;

    if (profile == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
          backgroundColor: const Color(0xFF5D4037),
        ),
        body: const Center(child: Text('No profile found. Please sign in.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: const Color(0xFF5D4037),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black26,
                              blurRadius: 6,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: avatarWidget(profile.profileImage, 60),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onTap: _isUploading ? null : _pickAndUploadAvatar,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: Colors.black26, blurRadius: 4),
                              ],
                            ),
                            child: const Icon(
                              Icons.edit,
                              size: 18,
                              color: Colors.brown,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isUploading ? null : _pickAndUploadAvatar,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: const Text('Change Image'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5D4037),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: profile.profileImage == null
                            ? null
                            : _removeImage,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Remove Image'),
                      ),
                    ],
                  ),
                  if (_isUploading)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Name',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              width: double.infinity,
              child: Text(
                profile.name.isNotEmpty ? profile.name : 'Unnamed',
                style: GoogleFonts.poppins(),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Email',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              width: double.infinity,
              child: Text(profile.email, style: GoogleFonts.poppins()),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddressListScreen()),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5D4037),
              ),
              child: const Text('Manage Addresses'),
            ),
            const SizedBox(height: 30),
            const Divider(thickness: 1, color: Color(0xFF5D4037)),
            const SizedBox(height: 15),
            Text(
              'Your Addresses',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (addressProvider.addresses.isEmpty)
              const Text('No addresses found.')
            else
              Column(
                children: addressProvider.addresses.map((Address address) {
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      title: Text(address.label),
                      subtitle: Text('${address.line1}, ${address.city}'),
                      trailing: address.isDefault
                          ? const Icon(Icons.check, color: Colors.green)
                          : null,
                      onTap: () async {
                        final changed = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                AddEditAddressScreen(address: address),
                          ),
                        );
                        if (changed == true) {
                          await addressProvider.fetchAddresses();
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}
