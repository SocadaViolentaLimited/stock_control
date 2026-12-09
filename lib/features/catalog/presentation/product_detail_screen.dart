import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/product.dart';
import '../../../shared/providers/app_providers.dart';
import '../../operations/presentation/receive_screen.dart';
import '../../operations/presentation/issue_screen.dart';
import '../../operations/presentation/transfer_screen.dart';
import '../../operations/presentation/write_off_screen.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    // Подписка на Realtime изменения остатков именно для этого товара
    _channel = Supabase.instance.client
        .channel('public:stock_balances')
        .onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'stock_balances',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'product_id',
        value: widget.product.id,
      ),
      callback: (payload) {
        // Как только база меняется (например, с телефона), мы обновляем данные
        ref.invalidate(balancesProvider(widget.product.id));
      },
    )
        .subscribe();
  }

  @override
  void dispose() {
    _channel?.unsubscribe();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final balancesAsync = ref.watch(balancesProvider(widget.product.id));

    return Scaffold(
      appBar: AppBar(title: Text(widget.product.name)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Артикул: ${widget.product.sku}', style: const TextStyle(fontSize: 16)),
                Text('Штрихкод: ${widget.product.barcode ?? "Нет"}'),
                Text('Мин. остаток: ${widget.product.minStock} ${widget.product.unit}'),
              ],
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8.0),
            child: Text('Остатки на складах:', style: TextStyle(fontWeight: FontWeight.bold)),
          ),

          Expanded(
            child: balancesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Ошибка: $err')),
              data: (balances) {
                if (balances.isEmpty) {
                  return const Center(child: Text('Нет остатков ни на одном складе'));
                }
                return ListView.builder(
                  itemCount: balances.length,
                  itemBuilder: (context, index) {
                    final balance = balances[index];
                    return ListTile(
                      leading: const Icon(Icons.warehouse),
                      title: Text(balance.warehouseName),
                      trailing: Text(
                        '${balance.quantity} ${balance.unit}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: balance.quantity <= widget.product.minStock ? Colors.red : Colors.green,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _buildActionButton(
                      context, ref,
                      'Принять',
                      Icons.add_box,
                      Colors.green,
                          () => _openScreen(context, ref, ReceiveScreen(product: widget.product))
                  ),
                  _buildActionButton(
                      context, ref,
                      'Выдать',
                      Icons.outbox,
                      Colors.orange,
                          () => _openScreen(context, ref, IssueScreen(product: widget.product))
                  ),
                  _buildActionButton(
                      context, ref,
                      'Списать',
                      Icons.delete_forever,
                      Colors.red,
                          () => _openScreen(context, ref, WriteOffScreen(product: widget.product))
                  ),
                  _buildActionButton(
                      context, ref,
                      'Переместить',
                      Icons.swap_horiz,
                      Colors.blue,
                          () => _openScreen(context, ref, TransferScreen(product: widget.product))
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, WidgetRef ref, String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 85,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  void _openScreen(BuildContext context, WidgetRef ref, Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    ref.invalidate(balancesProvider(widget.product.id));
  }
}