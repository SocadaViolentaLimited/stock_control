import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/product.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';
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
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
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

  // ЛОГИКА ЗАГРУЗКИ ФОТО
  Future<void> _uploadImage() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    setState(() => _isUploading = true);
    try {
      final file = File(image.path);
      final fileName = '${widget.product.id}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      // Загружаем в Supabase Storage (bucket 'images')
      await Supabase.instance.client.storage
          .from('images')
          .upload(fileName, file);

      // Получаем публичную ссылку
      final publicUrl = Supabase.instance.client.storage
          .from('images')
          .getPublicUrl(fileName);

      // Обновляем таблицу products
      await Supabase.instance.client
          .from('products')
          .update({'image_url': publicUrl})
          .eq('id', widget.product.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Фото успешно обновлено!')));
        // Перезагружаем каталог, чтобы фото обновилось везде
        ref.invalidate(productsProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка загрузки: $e'), backgroundColor: Colors.redAccent));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final balancesAsync = ref.watch(balancesProvider(widget.product.id));
    final profile = ref.watch(currentProfileProvider).value;
    final canDoOperations = profile?.role == 'manager' || profile?.role == 'storekeeper';

    // Для отображения актуального фото после загрузки
    final imageUrl = widget.product.imageUrl;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(widget.product.name, style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassContainer(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // БЛОК ФОТО
                  Center(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          height: 150,
                          width: 150,
                          decoration: BoxDecoration(
                            color: Colors.white12,
                            borderRadius: BorderRadius.circular(16),
                            image: imageUrl != null
                                ? DecorationImage(image: NetworkImage(imageUrl), fit: BoxFit.cover)
                                : null,
                          ),
                          child: imageUrl == null
                              ? const Icon(Icons.inventory, size: 60, color: Colors.white54)
                              : null,
                        ),
                        if (canDoOperations) // Загружать фото могут только кладовщик/руководитель
                          Container(
                            margin: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                            child: IconButton(
                              icon: _isUploading
                                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                              onPressed: _isUploading ? null : _uploadImage,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(widget.product.name, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Артикул: ${widget.product.sku}', style: const TextStyle(color: Colors.white70, fontSize: 16)),
                  Text('Штрихкод: ${widget.product.barcode ?? "Нет"}', style: const TextStyle(color: Colors.white70, fontSize: 16)),
                  Text('Мин. остаток: ${widget.product.minStock} ${widget.product.unit}', style: const TextStyle(color: Colors.white70, fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text('Остатки на складах:', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            balancesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Text('Ошибка: $err', style: const TextStyle(color: Colors.red)),
              data: (balances) {
                if (balances.isEmpty) {
                  return const GlassContainer(child: Text('Нет остатков', style: TextStyle(color: Colors.white54)));
                }
                return Column(
                  children: balances.map((balance) {
                    final isLow = balance.quantity <= widget.product.minStock;
                    return GlassContainer(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.warehouse, color: Colors.blueAccent),
                              const SizedBox(width: 12),
                              Text(balance.warehouseName, style: const TextStyle(color: Colors.white, fontSize: 16)),
                            ],
                          ),
                          Text(
                            '${balance.quantity} ${balance.unit}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isLow ? Colors.redAccent : Colors.greenAccent,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 32),

            if (canDoOperations)
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  _buildActionButton(context, ref, 'Принять', Icons.add_box, Colors.greenAccent, () => _openScreen(context, ref, ReceiveScreen(product: widget.product))),
                  _buildActionButton(context, ref, 'Выдать', Icons.outbox, Colors.orangeAccent, () => _openScreen(context, ref, IssueScreen(product: widget.product))),
                  _buildActionButton(context, ref, 'Списать', Icons.delete_forever, Colors.redAccent, () => _openScreen(context, ref, WriteOffScreen(product: widget.product))),
                  _buildActionButton(context, ref, 'Переместить', Icons.swap_horiz, Colors.blueAccent, () => _openScreen(context, ref, TransferScreen(product: widget.product))),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, WidgetRef ref, String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 90,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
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