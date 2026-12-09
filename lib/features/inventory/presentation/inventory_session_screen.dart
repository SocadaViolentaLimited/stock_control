import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/inventory_session.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';

class InventorySessionScreen extends ConsumerStatefulWidget {
  final String sessionId;
  const InventorySessionScreen({super.key, required this.sessionId});

  @override
  ConsumerState<InventorySessionScreen> createState() => _InventorySessionScreenState();
}

class _InventorySessionScreenState extends ConsumerState<InventorySessionScreen> {
  final Map<String, TextEditingController> _controllers = {};
  bool _isProcessing = false;

  @override
  void dispose() {
    for (var c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(inventoryItemsProvider(widget.sessionId));
    final profile = ref.watch(currentProfileProvider).value;
    final isManager = profile?.role == 'manager';
    final isStorekeeper = profile?.role == 'storekeeper';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Пересчет', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err', style: const TextStyle(color: Colors.white))),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('В этой сессии нет товаров', style: TextStyle(color: Colors.white54)));
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    if (!_controllers.containsKey(item.id)) {
                      _controllers[item.id] = TextEditingController(text: item.actualQuantity.toString());
                    }

                    return GlassContainer(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.productName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                Text('По базе: ${item.systemQuantity} ${item.unit}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 100,
                            child: TextField(
                              controller: _controllers[item.id],
                              keyboardType: TextInputType.number,
                              enabled: isStorekeeper,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: Colors.black26,
                                suffixText: item.unit,
                                suffixStyle: const TextStyle(color: Colors.white70),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                                contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                              ),
                              onChanged: (val) {
                                final qty = double.tryParse(val);
                                if (qty != null) {
                                  item.actualQuantity = qty;
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // Кнопки действий
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: _isProcessing ? null : () async {
                        setState(() => _isProcessing = true);
                        try {
                          if (isStorekeeper) {
                            // Кладовщик сохраняет факт и отправляет
                            for (var item in items) {
                              final qty = double.tryParse(_controllers[item.id]!.text);
                              if (qty != null) {
                                await ref.read(inventoryRepositoryProvider).updateActualQuantity(item.id, qty);
                              }
                            }
                            await ref.read(inventoryRepositoryProvider).submitSession(widget.sessionId);
                            if (mounted) Navigator.pop(context);
                          } else if (isManager) {
                            // Руководитель подтверждает
                            await ref.read(inventoryRepositoryProvider).approveSession(widget.sessionId);
                            if (mounted) Navigator.pop(context);
                          } else {
                            if (mounted) Navigator.pop(context);
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red));
                          }
                        } finally {
                          if (mounted) setState(() => _isProcessing = false);
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: isManager ? Colors.greenAccent : Colors.blueAccent,
                        foregroundColor: isManager ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isProcessing
                          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(
                        isManager ? 'Подтвердить инвентаризацию' : (isStorekeeper ? 'Отправить на проверку' : 'Закрыть'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}