class DuckRecord {
  final DateTime date;
  final double rawYesterdayRemaining;
  final double cookedYesterdayRemaining;
  final double todayReceived;
  final double rawTodayRemaining;
  final double cookedTodayRemaining;

  DuckRecord({
    required this.date,
    required this.rawYesterdayRemaining,
    required this.cookedYesterdayRemaining,
    required this.todayReceived,
    required this.rawTodayRemaining,
    required this.cookedTodayRemaining,
  });

  double get totalYesterday => rawYesterdayRemaining + cookedYesterdayRemaining;

  double get totalTodayRemaining => rawTodayRemaining + cookedTodayRemaining;

  double get todaySales => totalYesterday + todayReceived - totalTodayRemaining;

  bool get isValid => todaySales >= 0;

  DuckRecord copyWith({
    DateTime? date,
    double? rawYesterdayRemaining,
    double? cookedYesterdayRemaining,
    double? todayReceived,
    double? rawTodayRemaining,
    double? cookedTodayRemaining,
  }) {
    return DuckRecord(
      date: date ?? this.date,
      rawYesterdayRemaining: rawYesterdayRemaining ?? this.rawYesterdayRemaining,
      cookedYesterdayRemaining: cookedYesterdayRemaining ?? this.cookedYesterdayRemaining,
      todayReceived: todayReceived ?? this.todayReceived,
      rawTodayRemaining: rawTodayRemaining ?? this.rawTodayRemaining,
      cookedTodayRemaining: cookedTodayRemaining ?? this.cookedTodayRemaining,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(),
      'rawYesterdayRemaining': rawYesterdayRemaining,
      'cookedYesterdayRemaining': cookedYesterdayRemaining,
      'todayReceived': todayReceived,
      'rawTodayRemaining': rawTodayRemaining,
      'cookedTodayRemaining': cookedTodayRemaining,
    };
  }

  factory DuckRecord.fromJson(Map<String, dynamic> json) {
    return DuckRecord(
      date: DateTime.parse(json['date']),
      rawYesterdayRemaining: (json['rawYesterdayRemaining'] ?? 0).toDouble(),
      cookedYesterdayRemaining: (json['cookedYesterdayRemaining'] ?? 0).toDouble(),
      todayReceived: (json['todayReceived'] ?? 0).toDouble(),
      rawTodayRemaining: (json['rawTodayRemaining'] ?? 0).toDouble(),
      cookedTodayRemaining: (json['cookedTodayRemaining'] ?? 0).toDouble(),
    );
  }

  factory DuckRecord.empty(DateTime date) {
    return DuckRecord(
      date: date,
      rawYesterdayRemaining: 0.0,
      cookedYesterdayRemaining: 0.0,
      todayReceived: 0.0,
      rawTodayRemaining: 0.0,
      cookedTodayRemaining: 0.0,
    );
  }
}
