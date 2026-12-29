class DeliveryAddress {
  final String id;
  final String title;
  final String fullAddress;
  final String? phone;
  final bool isDefault;

  const DeliveryAddress({
    required this.id,
    required this.title,
    required this.fullAddress,
    this.phone,
    this.isDefault = false,
  });

  DeliveryAddress copyWith({
    String? title,
    String? fullAddress,
    String? phone,
    bool? isDefault,
  }) {
    return DeliveryAddress(
      id: id,
      title: title ?? this.title,
      fullAddress: fullAddress ?? this.fullAddress,
      phone: phone ?? this.phone,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'fullAddress': fullAddress,
        'phone': phone,
        'isDefault': isDefault,
      };

  factory DeliveryAddress.fromJson(Map<String, dynamic> j) => DeliveryAddress(
        id: j['id'] as String? ?? '',
        title: j['title'] as String? ?? '',
        fullAddress: j['fullAddress'] as String? ?? '',
        phone: j['phone'] as String?,
        isDefault: j['isDefault'] as bool? ?? false,
      );
}

enum DeliveryType { delivery, pickup }

extension DeliveryTypeX on DeliveryType {
  String get label =>
      this == DeliveryType.pickup ? 'تحویل حضوری' : 'ارسال به آدرس';

  String get code => this == DeliveryType.pickup ? 'pickup' : 'delivery';
}

DeliveryType deliveryTypeFromCode(String? c) =>
    c == 'pickup' ? DeliveryType.pickup : DeliveryType.delivery;
