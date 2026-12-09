import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';
import '../../../core/utils/export_utils.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final profile = ref.watch(currentProfileProvider).value;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Дашборд', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // Кнопка экспорта доступна только руководителю
          if (profile?.role == 'manager')
            IconButton(
              icon: const Icon(Icons.download, color: Colors.white),
              tooltip: 'Экспорт в Excel (CSV)',
              onPressed: () async {
                try {
                  final response = await Supabase.instance.client
                      .from('stock_balances')
                      .select('quantity, products(sku, name, unit), warehouses(name)');

                  final exportData = (response as List).map((row) {
                    return {
                      'sku': row['products']?['sku'],
                      'name': row['products']?['name'],
                      'warehouse': row['warehouses']?['name'],
                      'quantity': row['quantity'],
                      'unit': row['products']?['unit'],
                    };
                  }).toList();

                  await ExportUtils.exportStockToCsv(exportData);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка экспорта: $e')));
                  }
                }
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => ref.invalidate(dashboardStatsProvider),
          )
        ],
      ),
      body: statsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err', style: const TextStyle(color: Colors.white))),
        data: (stats) {
          final currencyFormat = NumberFormat.currency(locale: 'ru_KZ', symbol: '₸');

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  _buildStatCard(context, 'Стоимость', currencyFormat.format(stats['totalValue']), Colors.blueAccent),
                  const SizedBox(width: 12),
                  _buildStatCard(context, 'Позиций', stats['totalPositions'].toString(), Colors.greenAccent),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildStatCard(context, 'Дефицит', stats['deficitCount'].toString(), Colors.orangeAccent),
                  const SizedBox(width: 12),
                  _buildStatCard(context, 'Нет в наличии', stats['zeroCount'].toString(), Colors.redAccent),
                ],
              ),
              const SizedBox(height: 24),

              const Text('Движение за неделю', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 16),
              GlassContainer(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 200,
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              const days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
                              if (value.toInt() >= 0 && value.toInt() < 7) {
                                return Text(days[value.toInt()], style: const TextStyle(color: Colors.white54, fontSize: 10));
                              }
                              return const Text('');
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: const [
                            FlSpot(0, 3), FlSpot(1, 4), FlSpot(2, 3.5), FlSpot(3, 5), FlSpot(4, 4), FlSpot(5, 6), FlSpot(6, 5),
                          ],
                          isCurved: true,
                          color: Colors.blueAccent,
                          barWidth: 4,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(show: true, color: Colors.blueAccent.withOpacity(0.2)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),
              const Text('Последние операции', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),

              ...(stats['recentMovements'] as List).map((m) {
                final date = DateTime.parse(m['created_at']).toLocal();
                final timeStr = DateFormat('dd.MM HH:mm').format(date);
                final type = m['type'];
                final isReceipt = type == 'receipt' || type == 'return';

                return GlassContainer(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isReceipt ? Colors.greenAccent : Colors.redAccent).withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isReceipt ? Icons.add : Icons.remove,
                          color: isReceipt ? Colors.greenAccent : Colors.redAccent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m['products']?['name'] ?? 'Товар удален', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                            Text(timeStr, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                          ],
                        ),
                      ),
                      Text(
                        '${isReceipt ? '+' : '-'}${m['quantity']}',
                        style: TextStyle(
                          color: isReceipt ? Colors.greenAccent : Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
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
      child: GlassContainer(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}