class Product {
  final String id;
  final String sku;
  final String? barcode;
  final String name;
  final String unit;
  final String? imageUrl;
  final double minStock;

  Product({
    required this.id,
    required this.sku,
    this.barcode,
    required this.name,
    required this.unit,
    this.imageUrl,
    required this.minStock,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      sku: json['sku'],
      barcode: json['barcode'],
      name: json['name'],
      unit: json['unit'],
      imageUrl: json['image_url'],
      minStock: (json['min_stock'] ?? 0).toDouble(),
    );
  }
}