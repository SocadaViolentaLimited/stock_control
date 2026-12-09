import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';

class AccessScreen extends ConsumerStatefulWidget {
  const AccessScreen({super.key});

  @override
  ConsumerState<AccessScreen> createState() => _AccessScreenState();
}

class _AccessScreenState extends ConsumerState<AccessScreen> {
  Future<List<Map<String, dynamic>>> _getProfiles() async {
    final response = await Supabase.instance.client
        .from('profiles')
        .select('*, warehouse_access(warehouse_id, warehouses(name))')
        .order('full_name', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  // Функция для открытия окна редактирования
  void _showEditDialog(BuildContext context, Map<String, dynamic> profile, List<Map<String, dynamic>> allWarehouses) async {
    // Получаем текущие доступы сотрудника
    final currentAccessIds = (profile['warehouse_access'] as List)
        .map((a) => a['warehouse_id'] as String)
        .toList();

    // Временный список для чекбоксов
    List<String> selectedIds = List.from(currentAccessIds);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: const Color(0xFF1E293B),
              title: Text('Доступ для ${profile['full_name']}', style: const TextStyle(color: Colors.white, fontSize: 18)),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: allWarehouses.length,
                  itemBuilder: (context, index) {
                    final w = allWarehouses[index];
                    final wId = w['id'] as String;
                    final wName = w['name'] as String;
                    final isSelected = selectedIds.contains(wId);

                    return CheckboxListTile(
                      title: Text(wName, style: const TextStyle(color: Colors.white)),
                      value: isSelected,
                      activeColor: Colors.blueAccent,
                      checkColor: Colors.white,
                      onChanged: (bool? value) {
                        setStateDialog(() {
                          if (value == true) {
                            selectedIds.add(wId);
                          } else {
                            selectedIds.remove(wId);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Отмена', style: TextStyle(color: Colors.grey)),
                ),
                FilledButton(
                  onPressed: () async {
                    try {
                      // 1. Удаляем старые доступы
                      await Supabase.instance.client
                          .from('warehouse_access')
                          .delete()
                          .eq('profile_id', profile['id']);

                      // 2. Добавляем новые
                      if (selectedIds.isNotEmpty) {
                        final inserts = selectedIds.map((id) => {
                          'profile_id': profile['id'],
                          'warehouse_id': id,
                        }).toList();

                        await Supabase.instance.client
                            .from('warehouse_access')
                            .insert(inserts);
                      }

                      if (context.mounted) {
                        Navigator.pop(context);
                        setState(() {}); // Обновляем список на экране
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Доступы обновлены!'), backgroundColor: Colors.green),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Ошибка: $e'), backgroundColor: Colors.redAccent),
                        );
                      }
                    }
                  },
                  style: FilledButton.styleFrom(backgroundColor: Colors.blueAccent),
                  child: const Text('Сохранить'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final isManager = profile?.role == 'manager';
    final warehousesAsync = ref.watch(warehousesProvider);

    if (!isManager) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: Text('Доступ только для руководителя', style: TextStyle(color: Colors.white))),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Доступ', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: FutureBuilder(
        future: _getProfiles(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Ошибка: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
          }
          final profiles = snapshot.data ?? [];

          return warehousesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Center(child: Text('Ошибка складов: $e')),
            data: (allWarehouses) {
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: profiles.length,
                itemBuilder: (context, index) {
                  final p = profiles[index];
                  final accessList = p['warehouse_access'] as List? ?? [];

                  return InkWell(
                    onTap: () => _showEditDialog(context, p, allWarehouses), // Теперь открывается окно редактирования
                    borderRadius: BorderRadius.circular(20),
                    child: GlassContainer(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(p['full_name'] ?? 'Без имени', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                                child: Text(p['role'].toString().toUpperCase(), style: const TextStyle(color: Colors.blueAccent, fontSize: 12)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: accessList.map((a) {
                              final wName = a['warehouses']?['name'] ?? 'Склад';
                              return Chip(
                                label: Text(wName, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                backgroundColor: Colors.white10,
                                side: BorderSide(color: Colors.white.withOpacity(0.2)),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}