class Recommendation {
  final String productId;
  final String productName;
  final String unit;
  final double currentStock;
  final double incomingStock;
  final double recommendedQty;

  Recommendation({
    required this.productId,
    required this.productName,
    required this.unit,
    required this.currentStock,
    required this.incomingStock,
    required this.recommendedQty,
  });

  factory Recommendation.fromJson(Map<String, dynamic> json) {
    return Recommendation(
      productId: json['product_id'],
      productName: json['product_name'],
      unit: json['unit'],
      currentStock: (json['current_stock'] ?? 0).toDouble(),
      incomingStock: (json['incoming_stock'] ?? 0).toDouble(),
      recommendedQty: (json['recommended_qty'] ?? 0).toDouble(),
    );
  }
}