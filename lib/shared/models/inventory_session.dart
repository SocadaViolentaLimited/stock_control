class InventoryItem {
  final String id;
  final String productId;
  final String productName;
  final String unit;
  final double systemQuantity;
  double actualQuantity;

  InventoryItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.systemQuantity,
    required this.actualQuantity,
  });

  factory InventoryItem.fromJson(Map<String, dynamic> json) {
    return InventoryItem(
      id: json['id'],
      productId: json['product_id'],
      productName: json['products']?['name'] ?? 'Товар',
      unit: json['products']?['unit'] ?? 'шт',
      systemQuantity: (json['system_quantity'] ?? 0).toDouble(),
      actualQuantity: (json['actual_quantity'] ?? 0).toDouble(),
    );
  }
}

class InventorySession {
  final String id;
  final String warehouseId;
  final String warehouseName;
  final String status;
  final String? createdBy;
  final DateTime createdAt;

  InventorySession({
    required this.id,
    required this.warehouseId,
    required this.warehouseName,
    required this.status,
    this.createdBy,
    required this.createdAt,
  });

  factory InventorySession.fromJson(Map<String, dynamic> json) {
    return InventorySession(
      id: json['id'],
      warehouseId: json['warehouse_id'],
      warehouseName: json['warehouses']?['name'] ?? 'Неизвестный склад',
      status: json['status'],
      createdBy: json['created_by'],
      createdAt: DateTime.parse(json['created_at']).toLocal(),
    );
  }
}