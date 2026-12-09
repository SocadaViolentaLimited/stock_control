import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/product.dart';
import '../../../shared/providers/app_providers.dart';

class WriteOffScreen extends ConsumerStatefulWidget {
  final Product product;
  const WriteOffScreen({super.key, required this.product});

  @override
  ConsumerState<WriteOffScreen> createState() => _WriteOffScreenState();
}

class _WriteOffScreenState extends ConsumerState<WriteOffScreen> {
  final _qtyController = TextEditingController();
  final _reasonController = TextEditingController();
  String? _selectedWarehouseId;
  bool _isLoading = false;

  void _submit() async {
    final qty = double.tryParse(_qtyController.text);
    if (qty == null || qty <= 0 || _selectedWarehouseId == null || _reasonController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заполните все поля (причина обязательна!)')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(movementRepositoryProvider).processMovement(
        productId: widget.product.id,
        warehouseId: _selectedWarehouseId!,
        quantity: qty,
        type: 'write_off',
        reason: _reasonController.text,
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
      appBar: AppBar(title: const Text('Списание товара')),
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
            const SizedBox(height: 16),
            TextField(
              controller: _reasonController,
              decoration: const InputDecoration(labelText: 'Причина списания * (Брак, порча)'),
            ),
            const SizedBox(height: 16),
            warehousesAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, s) => Text('Ошибка: $e'),
              data: (warehouses) {
                return DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Склад списания'),
                  items: warehouses.map((w) => DropdownMenuItem(
                    value: w['id'] as String,
                    child: Text(w['name'] as String),
                  )).toList(),
                  onChanged: (val) => setState(() => _selectedWarehouseId = val),
                );
              },
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isLoading ? null : _submit,
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: _isLoading ? const CircularProgressIndicator() : const Text('Списать'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}