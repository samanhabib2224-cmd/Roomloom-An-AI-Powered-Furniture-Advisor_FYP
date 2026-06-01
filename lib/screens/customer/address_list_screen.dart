// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:roomloom/providers/address_provider.dart';
import 'package:roomloom/screens/customer/add_edit_address_screen.dart';
import 'package:roomloom/models/address.dart';

class AddressListScreen extends StatefulWidget {
  final bool isCheckout;

  const AddressListScreen({super.key, this.isCheckout = false});

  @override
  State<AddressListScreen> createState() => _AddressListScreenState();
}

class _AddressListScreenState extends State<AddressListScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Provider.of<AddressProvider>(
        context,
        listen: false,
      ).fetchAddresses();

      if (mounted) {
        setState(() => _loading = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final addressProvider = Provider.of<AddressProvider>(context);

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isCheckout ? "Select Shipping Address" : "Your Addresses",
        ),
        backgroundColor: const Color(0xFF5D4037),
      ),

      body: addressProvider.addresses.isEmpty
          ? const Center(child: Text("No addresses found."))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: addressProvider.addresses.length,
              itemBuilder: (context, index) {
                final address = addressProvider.addresses[index];

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  child: ListTile(
                    title: Text(address.label),
                    subtitle: Text("${address.line1}, ${address.city}"),

                    trailing: widget.isCheckout
                        ? null
                        : _buildTrailing(context, address),

                    onTap: () {
                      if (widget.isCheckout) {
                        Navigator.pop(context, address);
                      }
                    },
                  ),
                );
              },
            ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF5D4037),
        child: const Icon(Icons.add),

        onPressed: () async {
          final addressProvider = Provider.of<AddressProvider>(
            context,
            listen: false,
          );

          final changed = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddEditAddressScreen()),
          );

          if (changed == true) {
            await addressProvider.fetchAddresses();
          }
        },
      ),
    );
  }

  Widget _buildTrailing(BuildContext context, Address address) {
    final addressProvider = Provider.of<AddressProvider>(
      context,
      listen: false,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (address.isDefault) const Icon(Icons.check, color: Colors.green),

        IconButton(
          icon: const Icon(Icons.edit, color: Colors.brown),

          onPressed: () async {
            final changed = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddEditAddressScreen(address: address),
              ),
            );

            if (changed == true) {
              await addressProvider.fetchAddresses();
            }
          },
        ),

        IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),

          onPressed: () async {
            if (address.id == null) return;

            final ok = await addressProvider.deleteAddress(address.id);

            if (!ok) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Failed to delete')));
            }
          },
        ),

        PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'set_default' && address.id != null) {
              final ok = await addressProvider.setDefaultAddress(address.id!);

              if (!ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to set default')),
                );
              }
            }
          },

          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'set_default',
              child: Text('Set as default'),
            ),
          ],
        ),
      ],
    );
  }
}
