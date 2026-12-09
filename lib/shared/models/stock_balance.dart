class StockBalance {
  final String id;
  final String warehouseId;
  final String warehouseName;
  final double quantity;
  final String unit;

  StockBalance({
    required this.id,
    required this.warehouseId,
    required this.warehouseName,
    required this.quantity,
    required this.unit,
  });

  factory StockBalance.fromJson(Map<String, dynamic> json) {
    return StockBalance(
      id: json['id'],
      warehouseId: json['warehouse_id'],
      warehouseName: json['warehouses']?['name'] ?? 'Неизвестный склад',
      quantity: (json['quantity'] ?? 0).toDouble(),
      unit: json['products']?['unit'] ?? 'шт',
    );
  }
}