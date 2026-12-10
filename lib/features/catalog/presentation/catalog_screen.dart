import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../../shared/providers/app_providers.dart';
import '../../../core/widgets/glass_container.dart';
import 'barcode_scanner_screen.dart';
import 'product_detail_screen.dart';

class CatalogScreen extends ConsumerStatefulWidget {
  const CatalogScreen({super.key});

  @override
  ConsumerState<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends ConsumerState<CatalogScreen> {
  String _searchQuery = '';
  String _sortBy = 'name_asc';

  // ИСПРАВЛЕНО: Тип FaIconData вместо IconData
  FaIconData _getIconForProduct(String name) {
    final n = name.toLowerCase();
    if (n.contains('ноутбук')) return FontAwesomeIcons.laptop;
    if (n.contains('монитор')) return FontAwesomeIcons.desktop;
    if (n.contains('клавиатура')) return FontAwesomeIcons.keyboard;
    if (n.contains('мышка') || n.contains('мышь')) return FontAwesomeIcons.computerMouse;
    if (n.contains('кирпич') || n.contains('цемент') || n.contains('гипсокартон') || n.contains('песок')) return FontAwesomeIcons.trowel;
    if (n.contains('дрель')) return FontAwesomeIcons.screwdriverWrench;
    if (n.contains('отвертка')) return FontAwesomeIcons.screwdriver;
    if (n.contains('рулетка') || n.contains('уровень')) return FontAwesomeIcons.rulerCombined;
    if (n.contains('бумага')) return FontAwesomeIcons.fileLines;
    if (n.contains('ручка')) return FontAwesomeIcons.pen;
    if (n.contains('папка')) return FontAwesomeIcons.folder;
    if (n.contains('перчатки')) return FontAwesomeIcons.mitten;
    if (n.contains('ведро')) return FontAwesomeIcons.bucket;
    if (n.contains('мешки')) return FontAwesomeIcons.trash;
    if (n.contains('средство')) return FontAwesomeIcons.sprayCanSparkles;
    return FontAwesomeIcons.box;
  }

  Color _getColorForProduct(String name) {
    final n = name.toLowerCase();
    if (n.contains('ноутбук') || n.contains('монитор') || n.contains('клавиатура') || n.contains('мышка')) return Colors.blueAccent;
    if (n.contains('кирпич') || n.contains('цемент') || n.contains('песок')) return Colors.orangeAccent;
    if (n.contains('дрель') || n.contains('отвертка')) return Colors.yellowAccent;
    if (n.contains('бумага') || n.contains('ручка') || n.contains('папка')) return Colors.purpleAccent;
    return Colors.greenAccent;
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Каталог товаров', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BarcodeScannerScreen())),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Поиск по названию...',
                      hintStyle: const TextStyle(color: Colors.white54),
                      prefixIcon: const Icon(Icons.search, color: Colors.white54),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      dropdownColor: const Color(0xFF1E293B),
                      value: _sortBy,
                      icon: const Icon(Icons.sort, color: Colors.white),
                      style: const TextStyle(color: Colors.white),
                      items: const [
                        DropdownMenuItem(value: 'name_asc', child: Text('А-Я')),
                        DropdownMenuItem(value: 'name_desc', child: Text('Я-А')),
                        DropdownMenuItem(value: 'sku', child: Text('Артикул')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _sortBy = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: productsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Ошибка: $err', style: const TextStyle(color: Colors.white))),
              data: (products) {
                var filtered = products.where((p) => p.name.toLowerCase().contains(_searchQuery)).toList();

                if (_sortBy == 'name_asc') {
                  filtered.sort((a, b) => a.name.compareTo(b.name));
                } else if (_sortBy == 'name_desc') {
                  filtered.sort((a, b) => b.name.compareTo(a.name));
                } else if (_sortBy == 'sku') {
                  filtered.sort((a, b) => a.sku.compareTo(b.sku));
                }

                if (filtered.isEmpty) {
                  return const Center(child: Text('Товаров не найдено', style: TextStyle(color: Colors.white54)));
                }

                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(productsProvider),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final product = filtered[index];
                      final itemColor = _getColorForProduct(product.name);

                      return GlassContainer(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 50, height: 50,
                            decoration: BoxDecoration(
                              color: itemColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: FaIcon(
                                _getIconForProduct(product.name),
                                color: itemColor,
                                size: 24,
                              ),
                            ),
                          ),
                          title: Text(product.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          subtitle: Text('Артикул: ${product.sku}', style: const TextStyle(color: Colors.white54)),
                          trailing: const Icon(Icons.chevron_right, color: Colors.white54),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)),
                            );
                          },
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}