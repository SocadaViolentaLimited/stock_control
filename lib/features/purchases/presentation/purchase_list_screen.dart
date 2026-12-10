import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';
import 'purchase_create_screen.dart';
import 'recommendations_screen.dart'; // Импорт экрана рекомендаций

class PurchaseListScreen extends ConsumerWidget {
  const PurchaseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(purchaseOrdersProvider);
    final profile = ref.watch(currentProfileProvider).value;
    final canCreate = profile?.role == 'purchaser' || profile?.role == 'manager';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Закупки', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // Кнопка Рекомендаций (желтая лампочка)
          if (canCreate)
            IconButton(
              icon: const Icon(Icons.lightbulb, color: Colors.amber),
              tooltip: 'Рекомендации по закупкам',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const RecommendationsScreen()),
                );
              },
            ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchaseCreateScreen())),
        backgroundColor: Colors.blueAccent,
        icon: const Icon(Icons.add),
        label: const Text('Новый заказ'),
      )
          : null,
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err', style: const TextStyle(color: Colors.white))),
        data: (orders) {
          if (orders.isEmpty) {
            return const Center(child: Text('Заказов пока нет', style: TextStyle(color: Colors.white54)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];

              Color statusColor = Colors.grey;
              if (order.status == 'ordered') statusColor = Colors.blueAccent;
              if (order.status == 'partially_received') statusColor = Colors.orangeAccent;
              if (order.status == 'received') statusColor = Colors.greenAccent;
              if (order.status == 'cancelled') statusColor = Colors.redAccent;

              return GlassContainer(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(order.supplierName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                          child: Text(order.status.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('Ожидается: ${DateFormat('dd.MM.yyyy').format(order.expectedDate)}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    const Divider(color: Colors.white24, height: 24),

                    ...order.items.map((i) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('• ${i.productName}', style: const TextStyle(color: Colors.white70)),
                          Text('${i.quantity} шт. (получено ${i.receivedQuantity})', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                        ],
                      ),
                    )).toList(),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}