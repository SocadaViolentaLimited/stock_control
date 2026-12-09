class PurchaseOrder {
  final String id;
  final String supplierName;
  final String status;
  final DateTime expectedDate;
  final DateTime createdAt;
  final List<PurchaseItem> items;

  PurchaseOrder({
    required this.id,
    required this.supplierName,
    required this.status,
    required this.expectedDate,
    required this.createdAt,
    required this.items,
  });

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) {
    var list = json['purchase_items'] as List? ?? [];
    List<PurchaseItem> itemsList = list.map((i) => PurchaseItem.fromJson(i)).toList();

    return PurchaseOrder(
      id: json['id'],
      supplierName: json['suppliers']?['name'] ?? 'Неизвестный поставщик',
      status: json['status'],
      expectedDate: DateTime.parse(json['expected_date']).toLocal(),
      createdAt: DateTime.parse(json['created_at']).toLocal(),
      items: itemsList,
    );
  }
}

class PurchaseItem {
  final String productName;
  final double quantity;
  final double price;
  final double receivedQuantity;

  PurchaseItem({
    required this.productName,
    required this.quantity,
    required this.price,
    required this.receivedQuantity,
  });

  factory PurchaseItem.fromJson(Map<String, dynamic> json) {
    return PurchaseItem(
      productName: json['products']?['name'] ?? 'Товар',
      quantity: (json['quantity'] ?? 0).toDouble(),
      price: (json['price'] ?? 0).toDouble(),
      receivedQuantity: (json['received_quantity'] ?? 0).toDouble(),
    );
  }
}