import 'package:flutter/foundation.dart';
import '../models/duck_record.dart';
import '../main.dart';

class DataManager extends ChangeNotifier {
  List<DuckRecord> _records = [];
  bool _isLoading = false;

  List<DuckRecord> get records => _records;
  bool get isLoading => _isLoading;

  Future<void> loadRecords() async {
    _isLoading = true;
    notifyListeners();

    _records = await storageService.loadRecords();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addRecord(DuckRecord record) async {
    await storageService.addRecord(record);
    await loadRecords();
  }

  Future<void> saveRecords(List<DuckRecord> records) async {
    await storageService.saveRecords(records);
    await loadRecords();
  }

  Future<void> deleteRecord(DateTime date) async {
    await storageService.deleteRecord(date);
    await loadRecords();
  }

  Future<DuckRecord?> getRecordForDate(DateTime date) async {
    return storageService.getRecordForDate(date);
  }

  Future<DuckRecord?> getYesterdayRecord(DateTime today) async {
    return storageService.getYesterdayRecord(today);
  }

  Future<void> refresh() async {
    await loadRecords();
  }
}
