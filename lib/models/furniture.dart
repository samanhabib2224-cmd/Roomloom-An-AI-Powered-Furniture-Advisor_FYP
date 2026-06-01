// lib/models/furniture.dart
class Furniture {
  final int id;
  final String name;
  final double price;
  final String? condition;
  final bool isFeatured;
  final int categoryId;
  final String? imageUrl;
  final int? age;
  final String? quality;
  final String description;
  final String? color;
  final int stock;
  final String? categoryName;
  final String? uploadedByRole;
  final String? phone;
  List<String>? imageUrls;

  Furniture({
    required this.id,
    required this.name,
    required this.price,
    this.condition,
    required this.isFeatured,
    required this.categoryId,
    this.imageUrl,
    this.age,
    this.quality,
    required this.description,
    this.color,
    this.imageUrls,
    required this.stock,
    this.categoryName,
    this.uploadedByRole,
    this.phone,
  });

  factory Furniture.fromJson(Map<String, dynamic> json) {
    final List<dynamic>? imagesData =
        json['furniture_images'] as List<dynamic>?;

    return Furniture(
      id: json['id'] as int,
      name: json['name'] as String,
      price: double.parse(json['price'].toString()),
      condition: (json['condition'] as String?) ?? 'Unknown',
      isFeatured: (json['is_featured'] as bool?) ?? false,
      categoryId: json['category_id'] as int,
      categoryName: json['categories'] != null
          ? json['categories']['name']
          : null,
      imageUrl: (imagesData != null && imagesData.isNotEmpty)
          ? (imagesData.first['image_url'] as String)
          : (json['image_url'] as String?),
      age: json['age'] as int?,
      quality: json['quality'] as String?,
      description: (json['description'] as String?) ?? '',
      color: json['color'] as String?,
      stock: (json['stock'] as int?) ?? 0,
      uploadedByRole: json['uploaded_by_role'],
      phone: json['public_profiles']?['phone'],
      imageUrls: imagesData
          ?.map((e) => (e as Map<String, dynamic>)['image_url'] as String)
          .toList(),
    );
  }
}
