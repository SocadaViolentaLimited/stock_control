import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/product.dart';

class ProductRepository {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Product>> getProducts() async {
    final response = await _client
        .from('products')
        .select()
        .order('name', ascending: true)
        .limit(50); // Пока грузим первые 50 для теста

    return (response as List).map((json) => Product.fromJson(json)).toList();
  }

  Future<Product?> getProductByBarcode(String barcode) async {
    final response = await _client
        .from('products')
        .select()
        .eq('barcode', barcode)
        .maybeSingle();

    if (response != null) return Product.fromJson(response);
    return null;
  }
}