import 'dart:convert';
import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:csv/csv.dart';
import '../models/duck_record.dart';

class StorageService {
  static const String _recordsBoxName = 'duck_records';
  late Box<String> _recordsBox;

  Future<void> init() async {
    await Hive.initFlutter();
    _recordsBox = await Hive.openBox<String>(_recordsBoxName);
  }

  Future<List<DuckRecord>> loadRecords() async {
    final recordsJson = _recordsBox.get('all_records');
    if (recordsJson == null) return [];

    final List<dynamic> decoded = jsonDecode(recordsJson);
    return decoded.map((json) => DuckRecord.fromJson(json)).toList();
  }

  Future<void> saveRecords(List<DuckRecord> records) async {
    records.sort((a, b) => b.date.compareTo(a.date));
    final json = records.map((r) => r.toJson()).toList();
    await _recordsBox.put('all_records', jsonEncode(json));
  }

  Future<void> addRecord(DuckRecord record) async {
    final records = await loadRecords();
    final existingIndex = records.indexWhere((r) => _isSameDay(r.date, record.date));
    if (existingIndex >= 0) {
      records[existingIndex] = record;
    } else {
      records.add(record);
    }
    await saveRecords(records);
  }

  Future<void> deleteRecord(DateTime date) async {
    final records = await loadRecords();
    records.removeWhere((r) => _isSameDay(r.date, date));
    await saveRecords(records);
  }

  Future<DuckRecord?> getRecordForDate(DateTime date) async {
    final records = await loadRecords();
    try {
      return records.firstWhere((r) => _isSameDay(r.date, date));
    } catch (e) {
      return null;
    }
  }

  Future<DuckRecord?> getYesterdayRecord(DateTime today) async {
    final yesterday = today.subtract(const Duration(days: 1));
    return getRecordForDate(yesterday);
  }

  Future<String> exportToCsv() async {
    final records = await loadRecords();
    records.sort((a, b) => a.date.compareTo(b.date));

    final rows = <List<dynamic>>[
      [
        '日期',
        '昨天剩余生鸭',
        '昨天剩余熟鸭',
        '昨天剩余合计',
        '今日进货',
        '今日剩余生鸭',
        '今日剩余熟鸭',
        '今日剩余合计',
        '今日销售'
      ]
    ];

    for (final record in records) {
      rows.add([
        '${record.date.year}-${record.date.month.toString().padLeft(2, '0')}-${record.date.day.toString().padLeft(2, '0')}',
        record.rawYesterdayRemaining,
        record.cookedYesterdayRemaining,
        record.totalYesterday,
        record.todayReceived,
        record.rawTodayRemaining,
        record.cookedTodayRemaining,
        record.totalTodayRemaining,
        record.todaySales,
      ]);
    }

    final csvData = const ListToCsvConverter().convert(rows);
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/roast_duck_records_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(filePath);
    await file.writeAsString(csvData);
    return filePath;
  }

  Future<String> backupData() async {
    final records = await loadRecords();
    final directory = await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/roast_duck_backup_${DateTime.now().millisecondsSinceEpoch}.json';
    final file = File(filePath);
    await file.writeAsString(jsonEncode(records.map((r) => r.toJson()).toList()));
    return filePath;
  }

  Future<List<DuckRecord>?> importData(String filePath) async {
    try {
      final file = File(filePath);
      final content = await file.readAsString();
      final List<dynamic> decoded = jsonDecode(content);
      return decoded.map((json) => DuckRecord.fromJson(json)).toList();
    } catch (e) {
      return null;
    }
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
