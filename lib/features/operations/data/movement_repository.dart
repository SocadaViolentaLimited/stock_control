import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../shared/models/stock_balance.dart';

class MovementRepository {
  final SupabaseClient _client = Supabase.instance.client;
  final _uuid = const Uuid();

  Future<List<StockBalance>> getBalances(String productId) async {
    final response = await _client
        .from('stock_balances')
        .select('*, warehouses(name), products(unit)')
        .eq('product_id', productId)
        .order('quantity', ascending: false);

    return (response as List).map((json) => StockBalance.fromJson(json)).toList();
  }

  Future<List<Map<String, dynamic>>> getWarehouses() async {
    final response = await _client.from('warehouses').select();
    return List<Map<String, dynamic>>.from(response);
  }

  // Универсальная функция для Приемки/Выдачи/Списания
  Future<void> processMovement({
    required String productId,
    required String warehouseId,
    required double quantity,
    required String type, // 'receipt', 'issue', 'write_off'
    String? reason,
  }) async {
    final operationId = _uuid.v4(); // Защита от дублей

    await _client.rpc('process_stock_movement', params: {
      'p_operation_id': operationId,
      'p_type': type,
      'p_product_id': productId,
      'p_warehouse_id': warehouseId,
      'p_quantity': quantity,
      'p_reason': reason,
    });
  }

  // Функция для Перемещения
  Future<void> processTransfer({
    required String productId,
    required String fromWarehouseId,
    required String toWarehouseId,
    required double quantity,
  }) async {
    final operationId = _uuid.v4();

    await _client.rpc('process_transfer', params: {
      'p_operation_id': operationId,
      'p_product_id': productId,
      'p_from_warehouse_id': fromWarehouseId,
      'p_to_warehouse_id': toWarehouseId,
      'p_quantity': quantity,
    });
  }
}