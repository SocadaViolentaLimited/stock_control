import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/product.dart';
import '../../../shared/providers/app_providers.dart';

class TransferScreen extends ConsumerStatefulWidget {
  final Product product;
  const TransferScreen({super.key, required this.product});

  @override
  ConsumerState<TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends ConsumerState<TransferScreen> {
  final _qtyController = TextEditingController();
  String? _fromWarehouseId;
  String? _toWarehouseId;
  bool _isLoading = false;

  void _submit() async {
    final qty = double.tryParse(_qtyController.text);
    if (qty == null || qty <= 0 || _fromWarehouseId == null || _toWarehouseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заполните все поля корректно')));
      return;
    }
    if (_fromWarehouseId == _toWarehouseId) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Склады должны отличаться')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(movementRepositoryProvider).processTransfer(
        productId: widget.product.id,
        fromWarehouseId: _fromWarehouseId!,
        toWarehouseId: _toWarehouseId!,
        quantity: qty,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehousesAsync = ref.watch(warehousesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Перемещение товара')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Товар: ${widget.product.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            TextField(
              controller: _qtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Количество', suffixText: widget.product.unit),
            ),
            const SizedBox(height: 20),
            warehousesAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, s) => Text('Ошибка: $e'),
              data: (warehouses) {
                return Column(
                  children: [
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Откуда (Склад-источник)'),
                      items: warehouses.map((w) => DropdownMenuItem(
                        value: w['id'] as String,
                        child: Text(w['name'] as String),
                      )).toList(),
                      onChanged: (val) => setState(() => _fromWarehouseId = val),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Куда (Склад-получатель)'),
                      items: warehouses.map((w) => DropdownMenuItem(
                        value: w['id'] as String,
                        child: Text(w['name'] as String),
                      )).toList(),
                      onChanged: (val) => setState(() => _toWarehouseId = val),
                    ),
                  ],
                );
              },
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isLoading ? null : _submit,
                style: FilledButton.styleFrom(backgroundColor: Colors.blue),
                child: _isLoading ? const CircularProgressIndicator() : const Text('Переместить'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}