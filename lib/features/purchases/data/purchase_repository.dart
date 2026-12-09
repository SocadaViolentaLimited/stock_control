import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/purchase_order.dart';

class PurchaseRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<PurchaseOrder>> getOrders() async {
    final response = await _client
        .from('purchase_orders')
        .select('*, suppliers(name), purchase_items(quantity, price, received_quantity, products(name))')
        .order('created_at', ascending: false);

    return (response as List).map((json) => PurchaseOrder.fromJson(json)).toList();
  }

  Future<List<Map<String, dynamic>>> getSuppliers() async {
    final response = await _client.from('suppliers').select();
    return List<Map<String, dynamic>>.from(response);
  }

  Future<void> createOrder({
    required String supplierId,
    required DateTime expectedDate,
    required List<Map<String, dynamic>> items,
  }) async {
    final order = await _client.from('purchase_orders').insert({
      'supplier_id': supplierId,
      'status': 'ordered',
      'expected_date': expectedDate.toIso8601String().split('T')[0],
      'author_id': _client.auth.currentUser?.id,
    }).select().single();

    for (var item in items) {
      await _client.from('purchase_items').insert({
        'purchase_order_id': order['id'],
        'product_id': item['product_id'],
        'quantity': item['quantity'],
        'price': item['price'],
      });
    }
  }
}