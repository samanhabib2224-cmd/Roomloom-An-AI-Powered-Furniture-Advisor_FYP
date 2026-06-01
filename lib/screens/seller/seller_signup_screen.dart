// lib/screens/seller/seller_signup_screen.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:roomloom/screens/auth/signin_screen.dart';

class SellerSignupScreen extends StatefulWidget {
  const SellerSignupScreen({super.key});

  @override
  State<SellerSignupScreen> createState() => _SellerSignupScreenState();
}

class _SellerSignupScreenState extends State<SellerSignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _supabase = Supabase.instance.client;
  final _picker = ImagePicker();

  // ─── Controllers (profiles) ─────────────────────────────
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  // ─── Controllers (seller_profiles) ──────────────────────
  final _storeNameController = TextEditingController();
  final _storeAddressController = TextEditingController();
  final _cityController = TextEditingController();

  // ─── Files ──────────────────────────────────────────────
  XFile? _storePhoto;
  XFile? _cnicFront;
  XFile? _cnicBack;
  XFile? _tradeLicense; // optional

  bool _isLoading = false;
  bool _obscurePassword = true;

  // ─── Validators ─────────────────────────────────────────
  final _nameRegex = RegExp(r'^[A-Za-z ]+$');
  final _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );
  final _phoneRegex = RegExp(r'^[0-9]{10,15}$');

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _storeNameController.dispose();
    _storeAddressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  // ─── Pick Pakistan Cities ───────────────────────────────────
  final List<String> _pakistanCities = [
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
    "sargodha",
    "bahawalpur",
    "sukkur",
    "larkana",
    "abbottabad",
    "mardan",
    "bahawalnagar",
    "dera ghazi khan",
    "rahim yar khan",
  ];

  // ─── Pick File Helper ───────────────────────────────────
  Future<XFile?> _pickImage() async {
    return await _picker.pickImage(source: ImageSource.gallery);
  }

  // ─── Upload to Supabase Storage ─────────────────────────
  Future<String?> _uploadToStorage(XFile file, String userId) async {
    final supabase = Supabase.instance.client;
    final fileName =
        '$userId/${DateTime.now().millisecondsSinceEpoch}_${path.basename(file.name)}';

    if (kIsWeb) {
      // Web: read bytes and upload
      final bytes = await file.readAsBytes();
      await supabase.storage
          .from('seller-documents')
          .uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );
    } else {
      // Mobile: use File
      final f = File(file.path);
      await supabase.storage
          .from('seller-documents')
          .upload(fileName, f, fileOptions: const FileOptions(upsert: true));
    }

    return supabase.storage.from('seller-documents').getPublicUrl(fileName);
  }

  // ─── Submit Seller Signup ───────────────────────────────
  Future<void> _submitSellerSignup() async {
    if (!_formKey.currentState!.validate()) return;

    if (_storePhoto == null || _cnicFront == null || _cnicBack == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please upload all required documents')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1️⃣ Sign up user
      final authRes = await _supabase.auth.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        data: {'name': _nameController.text.trim()},
      );

      final user = authRes.user;
      if (user == null) throw Exception('Signup failed');

      // 2️⃣ Upload documents
      final storePhotoUrl = await _uploadToStorage(_storePhoto!, user.id);
      final cnicFrontUrl = await _uploadToStorage(_cnicFront!, user.id);
      final cnicBackUrl = await _uploadToStorage(_cnicBack!, user.id);
      final tradeLicenseUrl = _tradeLicense != null
          ? await _uploadToStorage(_tradeLicense!, user.id)
          : null;
      final cityInput = _cityController.text.trim().toLowerCase();

      // 3️⃣ Upsert profile (insert or update if exists)
      await _supabase.from('profiles').upsert({
        'id': user.id,
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'role': 'seller',
        'seller_status': 'pending',
      });

      // 4️⃣ Insert seller profile safely
      await _supabase.from('seller_profiles').upsert({
        'id': user.id,
        'store_name': _storeNameController.text.trim(),
        'store_address': _storeAddressController.text.trim(),
        'city': cityInput,
        'store_photo': storePhotoUrl,
        'cnic_front': cnicFrontUrl,
        'cnic_back': cnicBackUrl,
        'trade_license': tradeLicenseUrl,
      });

      // 5️⃣ Success dialog
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Request Submitted'),
          content: const Text(
            'Your seller request has been forwarded to admin.\n'
            'You will be notified via email after verification.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      // 6️⃣ Navigate to Sign In
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const SignInScreen()),
        (route) => false,
      );
    } catch (e, st) {
      debugPrint('Seller Signup Error: $e\n$st');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Signup failed: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ─── UI ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final headingColor = theme.primaryColor;

    Widget docTile(String label, XFile? file, VoidCallback onPick) {
      return ListTile(
        title: Text(label),
        subtitle: Text(file == null ? 'Not selected' : file.name),
        trailing: IconButton(
          icon: const Icon(Icons.upload_file),
          onPressed: onPick,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Seller Registration'),
        backgroundColor: headingColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person, color: theme.primaryColor),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Name is required';

                  if (v.trim().length < 3) return 'Name too short';

                  if (!_nameRegex.hasMatch(v.trim())) {
                    return 'Only alphabets allowed';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email, color: theme.primaryColor),
                ),
                validator: (v) => v == null || !_emailRegex.hasMatch(v)
                    ? 'Invalid email'
                    : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.password, color: theme.primaryColor),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Password required';

                  if (v.length < 6) return 'Min 6 characters';

                  if (!RegExp(r'[A-Z]').hasMatch(v)) {
                    return 'Add at least 1 uppercase letter';
                  }

                  if (!RegExp(r'[0-9]').hasMatch(v)) {
                    return 'Add at least 1 number';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: 'Phone',
                  prefixIcon: Icon(Icons.phone, color: theme.primaryColor),
                ),
                keyboardType: TextInputType.phone,
                validator: (v) => v == null || !_phoneRegex.hasMatch(v)
                    ? 'Enter valid phone number'
                    : null,
              ),

              const SizedBox(height: 24),
              Text(
                'Store Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _storeNameController,
                decoration: InputDecoration(
                  labelText: 'Store Name',
                  prefixIcon: Icon(Icons.store, color: theme.primaryColor),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _storeAddressController,
                decoration: InputDecoration(
                  labelText: 'Store Address',
                  prefixIcon: Icon(
                    Icons.location_on,
                    color: theme.primaryColor,
                  ),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),

              TextFormField(
                controller: _cityController,
                decoration: InputDecoration(
                  labelText: 'City',
                  prefixIcon: Icon(
                    Icons.location_city,
                    color: theme.primaryColor,
                  ),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'City is required';
                  }

                  final city = v.trim().toLowerCase();

                  if (!_pakistanCities.contains(city)) {
                    return 'Only Pakistan cities allowed';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 24),
              Text(
                'Required Documents',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: headingColor,
                ),
              ),
              const SizedBox(height: 8),

              docTile('Store Photo', _storePhoto, () async {
                final f = await _pickImage();
                if (f != null) setState(() => _storePhoto = f);
              }),
              docTile('CNIC Front', _cnicFront, () async {
                final f = await _pickImage();
                if (f != null) setState(() => _cnicFront = f);
              }),
              docTile('CNIC Back', _cnicBack, () async {
                final f = await _pickImage();
                if (f != null) setState(() => _cnicBack = f);
              }),
              docTile('Trade License (Optional)', _tradeLicense, () async {
                final f = await _pickImage();
                if (f != null) setState(() => _tradeLicense = f);
              }),

              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submitSellerSignup,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Create Seller Account',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
