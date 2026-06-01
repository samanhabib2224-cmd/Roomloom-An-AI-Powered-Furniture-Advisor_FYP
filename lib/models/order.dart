import 'order_item.dart';
import 'profile.dart';
import 'address.dart';

class Order {
  final int id;
  final String orderNumber;
  String status;
  final double totalPrice;
  final DateTime createdAt;
  final List<OrderItem> items;
  // NEW FIELDS
  final Profile? customer; // profile table
  final Address? shippingAddress; // address table
  final String? paymentMethod;
  final String? transactionStatus;

  Order({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.totalPrice,
    required this.createdAt,
    required this.items,
    this.customer,
    this.shippingAddress,
    this.paymentMethod,
    this.transactionStatus,
  });

  // convenience getters for screen
  String get customerName => customer?.name ?? '-';
  String get customerEmail => customer?.email ?? '-';
  String get shippingAddressText {
    if (shippingAddress == null) return '-';
    final a = shippingAddress!;
    return '${a.fullName}, ${a.line1}${a.line2 != null ? ', ${a.line2}' : ''}, ${a.city}, ${a.postalCode ?? ''}';
  }

  factory Order.fromJson(Map<String, dynamic> json, {List<OrderItem>? items}) {
    final itemsJson = json['order_items'] as List<dynamic>? ?? [];
    final profileJson = json['profiles'] as Map<String, dynamic>?;
    final addressJson = json['addresses'] as Map<String, dynamic>?;
    return Order(
      id: json['id'],
      orderNumber: json['order_number'] ?? 'N/A',
      status: json['status'] ?? 'pending',
      totalPrice: double.parse(json['total_price'].toString()),
      createdAt: DateTime.parse(json['created_at']),
      items: itemsJson.map((e) => OrderItem.fromJson(e)).toList(),
      // new properties for admin order details
      customer: profileJson != null ? Profile.fromMap(profileJson) : null,
      shippingAddress: addressJson != null
          ? Address.fromMap(addressJson)
          : null,
      paymentMethod: json['payment_method'] ?? 'COD',
      transactionStatus: json['transaction_status'] ?? 'Pending',
    );
  }
  // ✅ Computed property
  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);
}
