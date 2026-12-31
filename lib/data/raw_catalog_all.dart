import 'dart:convert';
import 'dart:io';
import 'catalog_part_0.dart';
import 'catalog_part_1.dart';
import 'catalog_part_2.dart';
import 'catalog_part_3.dart';
import 'catalog_part_4.dart';
import 'catalog_part_5.dart';
import 'catalog_part_6.dart';

/// فهرست کامل ۲۱۵ کالا — جایگزین کامل
List<List<String>> rawCatalogAll() {
  const parts = <String>[catalogPart0, catalogPart1, catalogPart2, catalogPart3, catalogPart4, catalogPart5, catalogPart6];
  final b64 = parts.join();
  final bytes = gzip.decode(base64Decode(b64));
  final list = jsonDecode(utf8.decode(bytes)) as List<dynamic>;
  return [
    for (final row in list) [for (final cell in (row as List)) cell.toString()],
  ];
}
