class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  final int stock;
  final bool isAvailable;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    this.stock = 0,
    this.isAvailable = true,
  });
}

// داده‌های نمونه
final List<Product> sampleProducts = [
  const Product(
    id: '1',
    name: 'کناف سقف ساده',
    description: 'ورق کناف استاندارد برای سقف کاذب',
    price: 185000,
    imageUrl: '',
    category: 'سقف',
    stock: 120,
  ),
  const Product(
    id: '2',
    name: 'کناف دیوار دوجداره',
    description: 'سیستم دیوار جداکننده با عایق صوتی',
    price: 320000,
    imageUrl: '',
    category: 'دیوار',
    stock: 45,
  ),
  const Product(
    id: '3',
    name: 'پروفیل U',
    description: 'پروفیل فلزی مخصوص کناف',
    price: 95000,
    imageUrl: '',
    category: 'پروفیل',
    stock: 200,
  ),
  const Product(
    id: '4',
    name: 'پیچ کناف',
    description: 'پیچ مخصوص اتصال ورق به سازه',
    price: 45000,
    imageUrl: '',
    category: 'اتصالات',
    stock: 500,
  ),
  const Product(
    id: '5',
    name: 'بتونه درزگیر',
    description: 'بتونه آماده مصرف برای درزگیری',
    price: 78000,
    imageUrl: '',
    category: 'مصالح',
    stock: 80,
  ),
  const Product(
    id: '6',
    name: 'نوار درزگیر',
    description: 'نوار مش فایبرگلاس',
    price: 32000,
    imageUrl: '',
    category: 'مصالح',
    stock: 150,
  ),
];
