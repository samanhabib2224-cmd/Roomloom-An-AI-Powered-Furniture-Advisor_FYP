class SellerProfile {
  final String id;
  final String storeName;
  final String storeAddress;
  final String city;
  final String? phone;
  final String? storePhoto;
  final String? cnicFront;
  final String? cnicBack;
  final String? tradeLicense;
  final DateTime? createdAt;

  SellerProfile({
    required this.id,
    required this.storeName,
    required this.storeAddress,
    required this.city,
    this.phone,
    this.storePhoto,
    this.cnicFront,
    this.cnicBack,
    this.tradeLicense,
    this.createdAt,
  });

  factory SellerProfile.fromJson(Map<String, dynamic> json) {
    return SellerProfile(
      id: json['id'],
      storeName: json['store_name'],
      storeAddress: json['store_address'],
      city: json['city'],
      phone: json['phone'],
      storePhoto: json['store_photo'],
      cnicFront: json['cnic_front'],
      cnicBack: json['cnic_back'],
      tradeLicense: json['trade_license'],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
  }
}
