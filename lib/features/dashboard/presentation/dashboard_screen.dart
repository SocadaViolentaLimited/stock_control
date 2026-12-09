import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/app_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Дашборд'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(dashboardStatsProvider),
          )
        ],
      ),
      body: statsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err')),
        data: (stats) {
          final currencyFormat = NumberFormat.currency(locale: 'ru_RU', symbol: '₽');

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Сетка карточек
              Row(
                children: [
                  _buildStatCard(context, 'Стоимость', currencyFormat.format(stats['totalValue']), Colors.blue),
                  const SizedBox(width: 12),
                  _buildStatCard(context, 'Позиций', stats['totalPositions'].toString(), Colors.green),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatCard(context, 'Дефицит', stats['deficitCount'].toString(), Colors.orange),
                  const SizedBox(width: 12),
                  _buildStatCard(context, 'Нет в наличии', stats['zeroCount'].toString(), Colors.red),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Последние операции', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),

              // Список последних операций
              ...(stats['recentMovements'] as List).map((m) {
                final date = DateTime.parse(m['created_at']).toLocal();
                final timeStr = DateFormat('dd.MM HH:mm').format(date);
                final type = m['type'];
                final isReceipt = type == 'receipt' || type == 'return';

                return ListTile(
                  leading: Icon(
                    isReceipt ? Icons.add_circle : Icons.remove_circle,
                    color: isReceipt ? Colors.green : Colors.red,
                  ),
                  title: Text(m['products']?['name'] ?? 'Товар удален'),
                  subtitle: Text(timeStr),
                  trailing: Text(
                    '${isReceipt ? '+' : '-'}${m['quantity']}',
                    style: TextStyle(
                        color: isReceipt ? Colors.green : Colors.red,
                        fontWeight: FontWeight.bold
                    ),
                  ),
                );
              }).toList(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}