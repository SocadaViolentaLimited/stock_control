import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/catalog/data/product_repository.dart';
import '../../features/operations/data/movement_repository.dart';
import '../../features/dashboard/data/dashboard_repository.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/stock_balance.dart';

// --- РЕПОЗИТОРИИ ---
final authRepositoryProvider = Provider((ref) => AuthRepository());
final productRepositoryProvider = Provider((ref) => ProductRepository());
final movementRepositoryProvider = Provider((ref) => MovementRepository());
final dashboardRepositoryProvider = Provider((ref) => DashboardRepository());

// --- ПОЛЬЗОВАТЕЛЬ И КАТАЛОГ ---
final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  return ref.watch(authRepositoryProvider).getCurrentProfile();
});

final productsProvider = FutureProvider<List<Product>>((ref) async {
  return ref.watch(productRepositoryProvider).getProducts();
});

// --- ОСТАТКИ И СКЛАДЫ ---
final balancesProvider = FutureProvider.family<List<StockBalance>, String>((ref, productId) async {
  return ref.watch(movementRepositoryProvider).getBalances(productId);
});

final warehousesProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(movementRepositoryProvider).getWarehouses();
});

// --- ДАШБОРД ---
final dashboardStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ref.watch(dashboardRepositoryProvider).getDashboardStats();
});

// --- REALTIME ПОДПИСКА ---
// Слушаем изменения остатков, чтобы обновлять UI
final realtimeBalancesProvider = StreamProvider.autoDispose<List<dynamic>>((ref) {
  return Supabase.instance.client
      .from('stock_balances')
      .stream(primaryKey: ['id'])
      .execute();
});