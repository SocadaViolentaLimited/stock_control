import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/providers/app_providers.dart';

class RequestCreateScreen extends ConsumerStatefulWidget {
  const RequestCreateScreen({super.key});

  @override
  ConsumerState<RequestCreateScreen> createState() => _RequestCreateScreenState();
}

class _RequestCreateScreenState extends ConsumerState<RequestCreateScreen> {
  String? _selectedProductId;
  final _qtyController = TextEditingController();
  bool _isLoading = false;

  void _submit() async {
    final qty = double.tryParse(_qtyController.text);
    if (_selectedProductId == null || qty == null || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заполните все поля')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      // 1. Создаем заявку
      final request = await Supabase.instance.client.from('requests').insert({
        'employee_id': user.id,
        'status': 'new',
      }).select().single();

      // 2. Создаем позицию
      await Supabase.instance.client.from('request_items').insert({
        'request_id': request['id'],
        'product_id': _selectedProductId,
        'quantity': qty,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заявка создана!')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Новая заявка на материалы')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            productsAsync.when(
              loading: () => const CircularProgressIndicator(),
              error: (e, s) => Text('Ошибка: $e'),
              data: (products) => DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Выберите товар', border: OutlineInputBorder()),
                items: products.map((p) => DropdownMenuItem(
                  value: p.id,
                  child: Text(p.name),
                )).toList(),
                onChanged: (val) => setState(() => _selectedProductId = val),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _qtyController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Количество', border: OutlineInputBorder()),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: _isLoading ? null : _submit,
                child: _isLoading ? const CircularProgressIndicator() : const Text('Отправить заявку'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}