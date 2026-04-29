import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/duck_record.dart';
import '../providers/data_manager.dart';

class DataEntryPage extends StatefulWidget {
  const DataEntryPage({super.key});

  @override
  State<DataEntryPage> createState() => _DataEntryPageState();
}

class _DataEntryPageState extends State<DataEntryPage> {
  DateTime _selectedDate = DateTime.now();
  final _rawYesterdayController = TextEditingController();
  final _cookedYesterdayController = TextEditingController();
  final _todayReceivedController = TextEditingController();
  final _rawTodayController = TextEditingController();
  final _cookedTodayController = TextEditingController();

  bool _isRawYesterdayAutoInherited = false;
  bool _isCookedYesterdayAutoInherited = false;
  String? _errorMessage;
  bool _isLoading = false;

  double get _totalYesterday =>
      _parseDouble(_rawYesterdayController.text) +
      _parseDouble(_cookedYesterdayController.text);

  double get _totalTodayRemaining =>
      _parseDouble(_rawTodayController.text) +
      _parseDouble(_cookedTodayController.text);

  double get _todaySales =>
      _totalYesterday + _parseDouble(_todayReceivedController.text) - _totalTodayRemaining;

  bool get _isValid => _todaySales >= 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _rawYesterdayController.dispose();
    _cookedYesterdayController.dispose();
    _todayReceivedController.dispose();
    _rawTodayController.dispose();
    _cookedTodayController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final dataManager = Provider.of<DataManager>(context, listen: false);
    final record = await dataManager.getRecordForDate(_selectedDate);
    if (record != null) {
      _rawYesterdayController.text = _formatDouble(record.rawYesterdayRemaining);
      _cookedYesterdayController.text = _formatDouble(record.cookedYesterdayRemaining);
      _todayReceivedController.text = _formatDouble(record.todayReceived);
      _rawTodayController.text = _formatDouble(record.rawTodayRemaining);
      _cookedTodayController.text = _formatDouble(record.cookedTodayRemaining);
      _isRawYesterdayAutoInherited = false;
      _isCookedYesterdayAutoInherited = false;
    } else {
      _rawYesterdayController.clear();
      _cookedYesterdayController.clear();
      _todayReceivedController.clear();
      _rawTodayController.clear();
      _cookedTodayController.clear();
      await _autoInheritFromYesterday();
    }

    setState(() => _isLoading = false);
  }

  Future<void> _autoInheritFromYesterday() async {
    final dataManager = Provider.of<DataManager>(context, listen: false);
    final yesterdayRecord = await dataManager.getYesterdayRecord(_selectedDate);
    if (yesterdayRecord != null) {
      setState(() {
        _rawYesterdayController.text = _formatDouble(yesterdayRecord.rawTodayRemaining);
        _cookedYesterdayController.text = _formatDouble(yesterdayRecord.cookedTodayRemaining);
        _isRawYesterdayAutoInherited = true;
        _isCookedYesterdayAutoInherited = true;
      });
    } else {
      setState(() {
        _isRawYesterdayAutoInherited = false;
        _isCookedYesterdayAutoInherited = false;
      });
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      locale: const Locale('zh', 'CN'),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _loadData();
      });
    }
  }

  double _parseDouble(String value) {
    try {
      return double.parse(value);
    } catch (e) {
      return 0.0;
    }
  }

  String _formatDouble(double value) {
    if (value == value.truncate()) {
      return value.truncate().toString();
    }
    return value.toString();
  }

  String _formatDate(DateTime date) {
    return '${date.year}年${date.month}月${date.day}日';
  }

  Future<void> _saveRecord() async {
    if (!_isValid) {
      setState(() {
        _errorMessage = '计算结果为负数，请检查输入数据';
      });
      return;
    }

    final record = DuckRecord(
      date: _selectedDate,
      rawYesterdayRemaining: _parseDouble(_rawYesterdayController.text),
      cookedYesterdayRemaining: _parseDouble(_cookedYesterdayController.text),
      todayReceived: _parseDouble(_todayReceivedController.text),
      rawTodayRemaining: _parseDouble(_rawTodayController.text),
      cookedTodayRemaining: _parseDouble(_cookedTodayController.text),
    );

    final dataManager = Provider.of<DataManager>(context, listen: false);
    await dataManager.addRecord(record);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('数据保存成功！')),
      );
      setState(() {
        _errorMessage = null;
      });
    }
  }

  Future<void> _resetToday() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认重置'),
        content: const Text('确定要重置今日数据吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _todayReceivedController.clear();
        _rawTodayController.clear();
        _cookedTodayController.clear();
        _errorMessage = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('数据录入'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: '刷新',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_today, color: Colors.blue),
                title: Text(
                  _formatDate(_selectedDate),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: const Icon(Icons.edit_calendar),
                onTap: _selectDate,
              ),
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: '昨日剩余库存',
              icon: Icons.history,
              color: Colors.grey,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildCompactInput(
                        label: '生鸭子',
                        controller: _rawYesterdayController,
                        color: Colors.blue,
                        isAutoInherited: _isRawYesterdayAutoInherited,
                        onChanged: () {
                          setState(() {
                            _isRawYesterdayAutoInherited = false;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCompactInput(
                        label: '熟鸭子',
                        controller: _cookedYesterdayController,
                        color: Colors.orange,
                        isAutoInherited: _isCookedYesterdayAutoInherited,
                        onChanged: () {
                          setState(() {
                            _isCookedYesterdayAutoInherited = false;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildTotalRow('昨日剩余合计', _totalYesterday, Colors.grey),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: '今日进货数量',
              icon: Icons.add_shopping_cart,
              color: Colors.blue,
              children: [
                _buildDoubleInputRow(
                  label: '今日总进货数量',
                  controller: _todayReceivedController,
                  color: Colors.green,
                  isLarge: true,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildSection(
              title: '今日剩余库存',
              icon: Icons.inventory_2,
              color: Colors.orange,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _buildCompactInput(
                        label: '生鸭子',
                        controller: _rawTodayController,
                        color: Colors.blue,
                        isAutoInherited: false,
                        onChanged: () {},
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildCompactInput(
                        label: '熟鸭子',
                        controller: _cookedTodayController,
                        color: Colors.orange,
                        isAutoInherited: false,
                        onChanged: () {},
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _buildTotalRow('今日剩余合计', _totalTodayRemaining, Colors.orange),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              color: _isValid ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.trending_up,
                          color: _isValid ? const Color(0xFF2E7D32) : Colors.red,
                          size: 28,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '今日销售',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _isValid ? const Color(0xFF2E7D32) : Colors.red,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _formatDouble(_todaySales),
                      style: TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.bold,
                        color: _isValid ? const Color(0xFF2E7D32) : Colors.red,
                      ),
                    ),
                    Text(
                      '只',
                      style: TextStyle(
                        fontSize: 24,
                        color: _isValid ? const Color(0xFF2E7D32) : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              color: Colors.grey.shade100,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  '计算公式：(${_formatDouble(_totalYesterday)} + ${_formatDouble(_parseDouble(_todayReceivedController.text))}) - ${_formatDouble(_totalTodayRemaining)} = ${_formatDouble(_todaySales)}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Card(
                color: const Color(0xFFFFEBEE),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _resetToday,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('重置今日'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isValid ? _saveRecord : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2E7D32),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      textStyle: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    child: const Text('保存记录'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildCompactInput({
    required String label,
    required TextEditingController controller,
    required Color color,
    required bool isAutoInherited,
    required VoidCallback onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (isAutoInherited) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, size: 12, color: Colors.orange),
                    SizedBox(width: 4),
                    Text(
                      '自动继承',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
          ],
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: TextStyle(
              color: color.withOpacity(0.3),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color.withOpacity(0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
            filled: true,
            fillColor: color.withOpacity(0.05),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          ),
          onChanged: (_) {
            onChanged();
            setState(() {});
          },
        ),
      ],
    );
  }

  Widget _buildDoubleInputRow({
    required String label,
    required TextEditingController controller,
    required Color color,
    required bool isLarge,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: isLarge ? 24 : 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
          ],
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: TextStyle(
              color: color.withOpacity(0.3),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color.withOpacity(0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: color, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: Colors.red),
            ),
            filled: true,
            fillColor: color.withOpacity(0.05),
          ),
          onChanged: (_) {
            setState(() {});
          },
        ),
      ],
    );
  }

  Widget _buildTotalRow(String label, double value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            _formatDouble(value),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
