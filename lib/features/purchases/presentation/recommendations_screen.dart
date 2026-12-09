import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';
import 'purchase_create_screen.dart';

class RecommendationsScreen extends ConsumerWidget {
  const RecommendationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recsAsync = ref.watch(recommendationsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Рекомендации по закупкам', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: recsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err', style: const TextStyle(color: Colors.white))),
        data: (recs) {
          if (recs.isEmpty) {
            return const Center(
              child: Text('Все товары в достатке! Закупки не требуются.', style: TextStyle(color: Colors.white54)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: recs.length,
            itemBuilder: (context, index) {
              final rec = recs[index];

              return GlassContainer(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rec.productName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Остаток: ${rec.currentStock} ${rec.unit}', style: const TextStyle(color: Colors.white70)),
                        Text('В пути: ${rec.incomingStock} ${rec.unit}', style: const TextStyle(color: Colors.orangeAccent)),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Рекомендуем закупить:', style: TextStyle(color: Colors.white70)),
                        Text(
                          '${rec.recommendedQty.toStringAsFixed(0)} ${rec.unit}',
                          style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          // Переходим на экран создания заказа
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const PurchaseCreateScreen()),
                          );
                        },
                        icon: const Icon(Icons.shopping_cart, color: Colors.blueAccent),
                        label: const Text('Заказать', style: TextStyle(color: Colors.blueAccent)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.blueAccent),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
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