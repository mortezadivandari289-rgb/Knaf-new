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
  final int lowStockThreshold;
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
    this.lowStockThreshold = 5,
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
    int? lowStockThreshold,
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
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      isAvailable: isAvailable ?? this.isAvailable,
      unit: unit ?? this.unit,
    );
  }
}
