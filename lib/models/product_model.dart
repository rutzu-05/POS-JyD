class ProductModel {
  final String id;
  final String name;
  final double price;
  final String category; // 'entradas', 'fondos', 'bebidas', 'postres'
  final bool isAvailable; 
  final List<String> modifierGroupIds;
  final String imageUrl; // New field for product image

  ProductModel({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    this.isAvailable = true,
    this.modifierGroupIds = const [],
    this.imageUrl = '',
  });

  // De Firebase a la App
  factory ProductModel.fromMap(Map<String, dynamic> map, String id) {
    return ProductModel(
      id: id,
      name: map['name'] ?? '',
      price: (map['price'] ?? 0).toDouble(),
      category: map['category'] ?? 'fondos',
      isAvailable: map['isAvailable'] ?? true,
      modifierGroupIds: List<String>.from(map['modifierGroupIds'] ?? []),
      imageUrl: map['imageUrl'] ?? '',
    );
  }

  // De la App a Firebase
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'category': category,
      'isAvailable': isAvailable,
      'modifierGroupIds': modifierGroupIds,
      'imageUrl': imageUrl,
    };
  }
}