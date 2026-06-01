// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/models/address.dart';
import 'package:roomloom/providers/address_provider.dart';
import 'package:flutter/services.dart'; // 👈 add this import

class AddEditAddressScreen extends StatefulWidget {
  final Address? address;
  const AddEditAddressScreen({super.key, this.address});

  @override
  State<AddEditAddressScreen> createState() => _AddEditAddressScreenState();
}

class _AddEditAddressScreenState extends State<AddEditAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _labelController;
  late TextEditingController _fullNameController;
  late TextEditingController _phoneController;
  late TextEditingController _line1Controller;
  late TextEditingController _line2Controller;
  late TextEditingController _cityController;
  late TextEditingController _postalCodeController;
  bool _isDefault = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final a = widget.address;
    _labelController = TextEditingController(text: a?.label ?? '');
    _fullNameController = TextEditingController(text: a?.fullName ?? '');
    _phoneController = TextEditingController(text: a?.phone ?? '');
    _line1Controller = TextEditingController(text: a?.line1 ?? '');
    _line2Controller = TextEditingController(text: a?.line2 ?? '');
    _cityController = TextEditingController(text: a?.city ?? '');
    _postalCodeController = TextEditingController(text: a?.postalCode ?? '');
    _isDefault = a?.isDefault ?? false;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _line1Controller.dispose();
    _line2Controller.dispose();
    _cityController.dispose();
    _postalCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final addressProvider = Provider.of<AddressProvider>(
      context,
      listen: false,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.address == null ? "Add Address" : "Edit Address"),
        backgroundColor: const Color(0xFF5D4037),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _labelController,
                decoration: const InputDecoration(
                  labelText: "Label",
                  hintText: 'Home, Office ...',
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter label';
                  if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(v.trim())) {
                    return 'Only alphabets allowed';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _fullNameController,
                decoration: const InputDecoration(
                  labelText: "Full Name",
                  hint: Text('Ali'),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter full name';
                  if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(v.trim())) {
                    return 'Only alphabets allowed';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: "Phone",
                  hint: Text('03123456789'),
                ),
                keyboardType: TextInputType.phone,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter phone';
                  if (v.length < 10 || v.length > 13) {
                    return 'Enter valid phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _line1Controller,
                decoration: const InputDecoration(
                  labelText: "Address Line 1",
                  hint: Text('H No 01, street no 01,city'),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter address line 1'
                    : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _line2Controller,
                decoration: const InputDecoration(
                  labelText: "Address Line 2",
                  hint: Text('H No 01, street no 01,city'),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _cityController,
                decoration: const InputDecoration(
                  labelText: "City",
                  hint: Text('Rawalpindi'),
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z ]')),
                ],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter city';
                  if (!RegExp(r'^[a-zA-Z ]+$').hasMatch(v.trim())) {
                    return 'Only alphabets allowed';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _postalCodeController,
                decoration: const InputDecoration(
                  labelText: "Postal Code",
                  hint: Text('0806'),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Enter postal code';
                  if (v.length < 4) return 'Invalid postal code';
                  return null;
                },
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                title: const Text("Set as default address"),
                value: _isDefault,
                onChanged: (val) => setState(() => _isDefault = val),
                activeColor: Colors.white,
                activeTrackColor: const Color(0xFF5D4037),
                inactiveTrackColor: Colors.grey.shade300,
                inactiveThumbColor: Colors.grey.shade400,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isSaving
                    ? null
                    : () async {
                        if (!_formKey.currentState!.validate()) return;
                        setState(() => _isSaving = true);

                        final addr = Address(
                          id: widget.address?.id,
                          label: _labelController.text.trim(),
                          fullName: _fullNameController.text.trim(),
                          phone: _phoneController.text.trim(),
                          line1: _line1Controller.text.trim(),
                          line2: _line2Controller.text.trim(),
                          city: _cityController.text.trim(),
                          postalCode: _postalCodeController.text.trim(),
                          isDefault: _isDefault,
                        );

                        bool ok = false;
                        if (widget.address == null) {
                          ok = await addressProvider.addAddress(addr);
                        } else {
                          ok = await addressProvider.updateAddress(addr);
                        }

                        setState(() => _isSaving = false);

                        if (ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                widget.address == null
                                    ? 'Address added'
                                    : 'Address updated',
                              ),
                            ),
                          );
                          Navigator.pop(context, true);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Failed to save address'),
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5D4037),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        widget.address == null
                            ? "Add Address"
                            : "Update Address",
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
