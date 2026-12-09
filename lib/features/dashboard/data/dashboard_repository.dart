import 'package:supabase_flutter/supabase_flutter.dart';

class DashboardRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<Map<String, dynamic>> getDashboardStats() async {
    // 1. Считаем общую стоимость и количество позиций
    // (цены доступны только manager/purchaser благодаря RLS)
    final costs = await _client
        .from('stock_balances')
        .select('quantity, product_costs(purchase_price)');

    double totalValue = 0;
    int totalPositions = 0;
    for (var row in costs) {
      final qty = (row['quantity'] ?? 0).toDouble();
      final price = (row['product_costs']?['purchase_price'] ?? 0).toDouble();
      totalValue += qty * price;
      totalPositions++;
    }

    // 2. Считаем дефицит (остаток <= минимума, но > 0) и нулевые остатки
    final balances = await _client
        .from('stock_balances')
        .select('quantity, products(min_stock)');

    int deficitCount = 0;
    int zeroCount = 0;
    for (var row in balances) {
      final qty = (row['quantity'] ?? 0).toDouble();
      final minStock = (row['products']?['min_stock'] ?? 0).toDouble();
      if (qty == 0) zeroCount++;
      if (qty <= minStock && qty > 0) deficitCount++;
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