class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final String subCategory;
  final String code;
  final int stock;
  final bool isAvailable;
  final String unit;

  const Product({
    required this.id,
    required this.name,
    this.description = '',
    this.price = 0,
    this.imageUrl = '',
    required this.category,
    this.subCategory = 'عمومی',
    this.code = '',
    this.stock = 0,
    this.isAvailable = true,
    this.unit = 'عدد',
  });

  Product copyWith({
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    String? category,
    String? subCategory,
    String? code,
    int? stock,
    bool? isAvailable,
    String? unit,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      subCategory: subCategory ?? this.subCategory,
      code: code ?? this.code,
      stock: stock ?? this.stock,
      isAvailable: isAvailable ?? this.isAvailable,
      unit: unit ?? this.unit,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'price': price,
        'imageUrl': imageUrl,
        'category': category,
        'subCategory': subCategory,
        'code': code,
        'stock': stock,
        'isAvailable': isAvailable,
        'unit': unit,
      };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: j['id'] as String? ?? '',
        name: j['name'] as String? ?? '',
        description: j['description'] as String? ?? '',
        price: (j['price'] as num?)?.toDouble() ?? 0,
        imageUrl: j['imageUrl'] as String? ?? '',
        category: j['category'] as String? ?? 'سایر',
        subCategory: j['subCategory'] as String? ?? 'عمومی',
        code: j['code'] as String? ?? '',
        stock: (j['stock'] as num?)?.toInt() ?? 0,
        isAvailable: j['isAvailable'] as bool? ?? true,
        unit: j['unit'] as String? ?? 'عدد',
      );
}
