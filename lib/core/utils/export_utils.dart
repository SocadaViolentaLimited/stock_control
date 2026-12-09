import 'dart:io';
import 'dart:convert'; // Нужен для utf8.encode
import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:js_interop'; // Новый способ работы с Web

// Условный импорт для Web (чтобы не ломалось на Windows/Android)
import 'package:web/web.dart' as web;

class ExportUtils {
  static Future<void> exportStockToCsv(List<Map<String, dynamic>> data) async {
    List<List<dynamic>> rows = [];
    rows.add(["Артикул", "Товар", "Склад", "Количество", "Ед. изм."]);

    for (var item in data) {
      rows.add([
        item['sku'] ?? '',
        item['name'] ?? '',
        item['warehouse'] ?? '',
        item['quantity'] ?? 0,
        item['unit'] ?? '',
      ]);
    }

    String csv = const ListToCsvConverter().convert(rows);

    // --- ЛОГИКА ДЛЯ WEB (Скачивание через браузер) ---
    if (kIsWeb) {
      // Кодируем строку в байты через utf8
      final bytes = utf8.encode(csv);

      // Создаем Blob и ссылку для скачивания
      final blob = web.Blob([bytes.toJS].toJS);
      final url = web.URL.createObjectURL(blob);

      final anchor = web.HTMLAnchorElement()
        ..href = url
        ..download = 'stock_export_${DateTime.now().millisecondsSinceEpoch}.csv';

      // Программно кликаем по ссылке
      anchor.click();

      // Очищаем память
      web.URL.revokeObjectURL(url);
      return;
    }

    // --- ЛОГИКА ДЛЯ MOBILE / DESKTOP ---
    final directory = await getTemporaryDirectory();
    final path = "${directory.path}/stock_export_${DateTime.now().millisecondsSinceEpoch}.csv";
    final file = File(path);
    await file.writeAsString(csv);

    // Открываем меню "Поделиться"
    await Share.shareXFiles([XFile(path)], text: 'Экспорт склада StockControl');
  }
}