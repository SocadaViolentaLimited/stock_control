import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/inventory_session.dart';

class InventoryRepository {
  final SupabaseClient _client = Supabase.instance.client;

  // Получить список всех сессий
  Future<List<InventorySession>> getSessions() async {
    final response = await _client
        .from('inventory_sessions')
        .select('*, warehouses(name)')
        .order('created_at', ascending: false);

    return (response as List).map((json) => InventorySession.fromJson(json)).toList();
  }

  // Получить позиции конкретной сессии
  Future<List<InventoryItem>> getSessionItems(String sessionId) async {
    final response = await _client
        .from('inventory_items')
        .select('*, products(name, unit)')
        .eq('session_id', sessionId);

    return (response as List).map((json) => InventoryItem.fromJson(json)).toList();
  }

  // Создать новую сессию (вызывается кладовщиком)
  Future<void> createSession(String warehouseId) async {
    // 1. Создаем сессию
    final session = await _client.from('inventory_sessions').insert({
      'warehouse_id': warehouseId,
      'status': 'draft',
      'created_by': _client.auth.currentUser?.id,
    }).select().single();

    // 2. Загружаем все остатки на этом складе и создаем позиции для пересчета
    final balances = await _client
        .from('stock_balances')
        .select('product_id, quantity')
        .eq('warehouse_id', warehouseId);

    for (var b in balances) {
      await _client.from('inventory_items').insert({
        'session_id': session['id'],
        'product_id': b['product_id'],
        'system_quantity': b['quantity'],
        'actual_quantity': b['quantity'], // По умолчанию факт = база
      });
    }
  }

  // Обновить фактическое количество
  Future<void> updateActualQuantity(String itemId, double actualQty) async {
    await _client.from('inventory_items').update({
      'actual_quantity': actualQty,
    }).eq('id', itemId);
  }

  // Отправить на подтверждение (кладовщик)
  Future<void> submitSession(String sessionId) async {
    await _client.from('inventory_sessions').update({
      'status': 'pending_approval',
    }).eq('id', sessionId);
  }

  // Подтвердить сессию (руководитель) - вызывает RPC
  Future<void> approveSession(String sessionId) async {
    await _client.rpc('approve_inventory', params: {
      'p_session_id': sessionId,
    });
  }
}