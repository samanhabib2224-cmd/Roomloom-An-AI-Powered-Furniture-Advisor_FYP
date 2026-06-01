class OrderItem {
  final int id;
  final int orderId;
  final int furnitureId;
  final int quantity;
  final double price;
  final String? furnitureName; // furniture.name
  final String? furnitureThumbnail; // first furniture_images.image_url
  String fulfillmentStatus;

  OrderItem({
    required this.id,
    required this.orderId,
    required this.furnitureId,
    required this.quantity,
    required this.price,
    this.furnitureName,
    this.furnitureThumbnail,
    this.fulfillmentStatus = 'pending',
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    // Safe parsing helper for integers
    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    // Safe parsing helper for doubles
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is double) return value;
      if (value is int) return value.toDouble();
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    // Furniture info
    final furniture = json['furniture'] as Map<String, dynamic>?;

    // Furniture images
    final images = furniture?['furniture_images'] as List<dynamic>?;

    return OrderItem(
      id: parseInt(json['id']),
      orderId: parseInt(json['order_id']),
      furnitureId: parseInt(json['furniture_id']),
      quantity: parseInt(json['quantity']),
      price: parseDouble(json['price']),
      furnitureName: furniture?['name'] as String?,
      furnitureThumbnail: (images != null && images.isNotEmpty)
          ? images[0]['image_url'] as String?
          : null,
      fulfillmentStatus: json['fulfillment_status'] ?? 'pending',
    );
  }
}
