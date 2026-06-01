class CartItem {
  final int id;
  final int furnitureId;
  final String name;
  final double price;
  final String? imageUrl;
  int quantity;

  CartItem({
    required this.id,
    required this.furnitureId,
    required this.name,
    required this.price,
    this.imageUrl,
    required this.quantity,
  });

  double get totalPrice => price * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'] as int,
      furnitureId: json['furniture_id'] as int,
      name: json['furniture_name'] ?? 'Unnamed',
      price: double.parse(json['furniture_price'].toString()),
      imageUrl: json['furniture_image_url'],
      quantity: json['quantity'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'furniture_id': furnitureId,
      'furniture_name': name,
      'furniture_price': price,
      'furniture_image_url': imageUrl,
      'quantity': quantity,
    };
  }
}
