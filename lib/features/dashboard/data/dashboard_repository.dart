import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<Map<String, dynamic>> getDashboardStats() async {
    // 1. Получаем остатки (для подсчета позиций и дефицита)
    final balances = await _client
        .from('stock_balances')
        .select('product_id, quantity, products(min_stock)');

    int totalPositions = balances.length;
    int deficitCount = 0;
    int zeroCount = 0;

    // Создаем Map для быстрого поиска остатков по ID товара
    Map<String, double> quantities = {};

    for (var row in balances) {
      final productId = row['product_id'];
      final qty = (row['quantity'] ?? 0).toDouble();
      final minStock = (row['products']?['min_stock'] ?? 0).toDouble();

      quantities[productId] = (quantities[productId] ?? 0) + qty;

      if (qty == 0) zeroCount++;
      if (qty <= minStock && qty > 0) deficitCount++;
    }

    // 2. Считаем общую стоимость
    double totalValue = 0;
    try {
      // Запрашиваем цены отдельно (доступно только manager и purchaser)
      final costs = await _client.from('product_costs').select('product_id, purchase_price');

      for (var cost in costs) {
        final productId = cost['product_id'];
        final price = (cost['purchase_price'] ?? 0).toDouble();
        final qty = quantities[productId] ?? 0;

        totalValue += qty * price;
      }
    } catch (e) {
      // Если у пользователя нет прав (например, он employee),
      // RLS заблокирует чтение product_costs, и мы просто оставим стоимость 0.
      print('Нет доступа к ценам: $e');
    }

    // 3. Последние операции
    final movements = await _client
        .from('stock_movements')
        .select('*, products(name)')
        .order('created_at', ascending: false)
        .limit(10);

    return {
      'totalValue': totalValue,
      'totalPositions': totalPositions,
      'deficitCount': deficitCount,
      'zeroCount': zeroCount,
      'recentMovements': movements,
    };
  }
}