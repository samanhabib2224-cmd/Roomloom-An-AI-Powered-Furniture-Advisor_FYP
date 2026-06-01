class Address {
  final int? id;
  final String label;
  final String fullName;
  final String phone;
  final String line1;
  final String? line2;
  final String city;
  final String? postalCode;
  final bool isDefault;

  Address({
    this.id,
    required this.label,
    required this.fullName,
    required this.phone,
    required this.line1,
    this.line2,
    required this.city,
    this.postalCode,
    required this.isDefault,
  });

  factory Address.fromMap(Map<String, dynamic> map) {
    return Address(
      id: map['id'],
      label: map['label'] ?? '',
      fullName: map['full_name'] ?? '',
      phone: map['phone'] ?? '',
      line1: map['line1'] ?? '',
      line2: map['line2'],
      city: map['city'] ?? '',
      postalCode: map['postal_code'],
      isDefault: map['is_default'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'full_name': fullName,
      'phone': phone,
      'line1': line1,
      'line2': line2,
      'city': city,
      'postal_code': postalCode,
      'is_default': isDefault,
    };
  }
}
