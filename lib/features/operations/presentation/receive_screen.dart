import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/models/product.dart';
import '../../../shared/providers/app_providers.dart';

class ReceiveScreen extends ConsumerStatefulWidget {
  final Product product;
  const ReceiveScreen({super.key, required this.product});

  @override
  ConsumerState<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends ConsumerState<ReceiveScreen> {
  final _qtyController = TextEditingController();
  final _invoiceController = TextEditingController();
  String? _selectedWarehouseId;
  bool _isLoading = false;
  File? _invoiceImage;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera); // Или gallery
    if (image != null) {
      setState(() => _invoiceImage = File(image.path));
    }
  }

  void _submit() async {
    final qty = double.tryParse(_qtyController.text);
    if (qty == null || qty <= 0 || _selectedWarehouseId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заполните все поля корректно')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      String? invoiceUrl;
      // 1. Если есть фото накладной, загружаем его
      if (_invoiceImage != null) {
        final fileName = 'invoice_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await Supabase.instance.client.storage
            .from('images')
            .upload(fileName, _invoiceImage!);
        invoiceUrl = Supabase.instance.client.storage
            .from('images')
            .getPublicUrl(fileName);
      }

      // 2. Проводим операцию. В reason пишем либо номер накладной, либо ссылку на фото
      final reasonText = _invoiceController.text.isNotEmpty
          ? 'Накладная №: ${_invoiceController.text}'
          : (invoiceUrl != null ? 'Фото: $invoiceUrl' : null);

      await ref.read(movementRepositoryProvider).processMovement(
        productId: widget.product.id,
        warehouseId: _selectedWarehouseId!,
        quantity: qty,
        type: 'receipt',
        reason: reasonText,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.redAccent));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final warehousesAsync = ref.watch(warehousesProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Приемка товара', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text('Товар: ${widget.product.name}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 20),
            TextField(
              controller: _qtyController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Количество',
                labelStyle: const TextStyle(color: Colors.white70),
                suffixText: widget.product.unit,
                suffixStyle: const TextStyle(color: Colors.white70),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _invoiceController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: '№ Накладной (необязательно)',
                labelStyle: const TextStyle(color: Colors.white70),
                filled: true,
                fillColor: Colors.black26,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            warehousesAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, s) => Text('Ошибка: $e', style: const TextStyle(color: Colors.white)),
              data: (warehouses) {
                return DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF1E293B),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Склад назначения',
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: Colors.black26,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  items: warehouses.map((w) => DropdownMenuItem(
                    value: w['id'] as String,
                    child: Text(w['name'] as String),
                  )).toList(),
                  onChanged: (val) => setState(() => _selectedWarehouseId = val),
                );
              },
            ),
            const SizedBox(height: 16),

            // Кнопка прикрепления фото
            OutlinedButton.icon(
              onPressed: _pickImage,
              icon: Icon(_invoiceImage != null ? Icons.check_circle : Icons.camera_alt, color: _invoiceImage != null ? Colors.greenAccent : Colors.blueAccent),
              label: Text(_invoiceImage != null ? 'Фото прикреплено' : 'Прикрепить фото накладной', style: TextStyle(color: _invoiceImage != null ? Colors.greenAccent : Colors.blueAccent)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: _invoiceImage != null ? Colors.greenAccent : Colors.blueAccent),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isLoading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.greenAccent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isLoading ? const CircularProgressIndicator() : const Text('Оформить приемку', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}