import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';
import 'inventory_session_screen.dart';

class InventoryListScreen extends ConsumerWidget {
  const InventoryListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(inventorySessionsProvider);
    final profile = ref.watch(currentProfileProvider).value;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Инвентаризация', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      floatingActionButton: (profile?.role == 'storekeeper' || profile?.role == 'manager')
          ? FloatingActionButton.extended(
        onPressed: () => _createSessionDialog(context, ref),
        backgroundColor: Colors.blueAccent,
        icon: const Icon(Icons.add),
        label: const Text('Новая сессия'),
      )
          : null,
      body: sessionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err', style: const TextStyle(color: Colors.white))),
        data: (sessions) {
          if (sessions.isEmpty) {
            return const Center(child: Text('Инвентаризаций еще не было', style: TextStyle(color: Colors.white54)));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sessions.length,
            itemBuilder: (context, index) {
              final session = sessions[index];

              Color statusColor = Colors.grey;
              if (session.status == 'draft') statusColor = Colors.blueAccent;
              if (session.status == 'pending_approval') statusColor = Colors.orangeAccent;
              if (session.status == 'approved') statusColor = Colors.greenAccent;

              return GlassContainer(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(session.warehouseName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text(DateFormat('dd.MM.yyyy HH:mm').format(session.createdAt), style: const TextStyle(color: Colors.white54)),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                    child: Text(session.status.toUpperCase(), style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => InventorySessionScreen(sessionId: session.id)),
                    ).then((_) => ref.invalidate(inventorySessionsProvider));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _createSessionDialog(BuildContext context, WidgetRef ref) async {
    final warehouses = await ref.read(warehousesProvider.future);
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text('Выберите склад', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: warehouses.map((w) => ListTile(
              title: Text(w['name'], style: const TextStyle(color: Colors.white)),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(inventoryRepositoryProvider).createSession(w['id']);
                ref.invalidate(inventorySessionsProvider);
              },
            )).toList(),
          ),
        );
      },
    );
  }
}