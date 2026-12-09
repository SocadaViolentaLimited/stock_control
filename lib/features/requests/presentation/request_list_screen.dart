import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';

class RequestListScreen extends ConsumerStatefulWidget {
  const RequestListScreen({super.key});

  @override
  ConsumerState<RequestListScreen> createState() => _RequestListScreenState();
}

class _RequestListScreenState extends ConsumerState<RequestListScreen> {
  Future<List<Map<String, dynamic>>> _getRequests() async {
    final response = await Supabase.instance.client
        .from('requests')
        .select('*, profiles(full_name), request_items(quantity, products(name))')
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  void _updateStatus(String requestId, String newStatus) async {
    try {
      await Supabase.instance.client
          .from('requests')
          .update({'status': newStatus})
          .eq('id', requestId);
      setState(() {});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final isManagerOrStorekeeper = profile?.role == 'manager' || profile?.role == 'storekeeper';

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Заявки', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: FutureBuilder(
        future: _getRequests(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Ошибка: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
          }
          final requests = snapshot.data ?? [];
          if (requests.isEmpty) {
            return const Center(child: Text('Заявок нет', style: TextStyle(color: Colors.white54)));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final req = requests[index];
              final status = req['status'];
              final date = DateTime.parse(req['created_at']).toLocal();
              final items = req['request_items'] as List;

              Color statusColor = Colors.grey;
              if (status == 'new') statusColor = Colors.blueAccent;
              if (status == 'approved') statusColor = Colors.orangeAccent;
              if (status == 'issued') statusColor = Colors.greenAccent;
              if (status == 'rejected') statusColor = Colors.redAccent;

              return GlassContainer(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('От: ${req['profiles']?['full_name'] ?? 'Сотрудник'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                          child: Text(status.toString().toUpperCase(), style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(DateFormat('dd.MM.yyyy HH:mm').format(date), style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    const Divider(color: Colors.white24, height: 24),
                    ...items.map((i) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('• ${i['products']?['name']} — ${i['quantity']} шт.', style: const TextStyle(color: Colors.white70)),
                    )).toList(),

                    if (isManagerOrStorekeeper && status == 'new') ...[
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: () => _updateStatus(req['id'], 'rejected'),
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.redAccent)),
                            child: const Text('Отклонить', style: TextStyle(color: Colors.redAccent)),
                          ),
                          const SizedBox(width: 12),
                          FilledButton(
                            onPressed: () => _updateStatus(req['id'], 'approved'),
                            style: FilledButton.styleFrom(backgroundColor: Colors.blueAccent),
                            child: const Text('Одобрить'),
                          ),
                        ],
                      )
                    ],
                    if (isManagerOrStorekeeper && status == 'approved') ...[
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: () => _updateStatus(req['id'], 'issued'),
                          icon: const Icon(Icons.check),
                          label: const Text('Выдать'),
                          style: FilledButton.styleFrom(backgroundColor: Colors.greenAccent, foregroundColor: Colors.black),
                        ),
                      )
                    ]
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