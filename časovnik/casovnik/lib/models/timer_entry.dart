import 'dart:convert';

class TimerEntry {
  final String id;
  String client;
  final int seconds;
  final DateTime date;

  TimerEntry({required this.id, required this.client, required this.seconds, required this.date});

  Map<String, dynamic> toJson() => {
        'id': id,
        'client': client,
        'seconds': seconds,
        'date': date.toIso8601String(),
      };

  static TimerEntry fromJson(Map<String, dynamic> j) => TimerEntry(
        id: j['id'] as String,
        client: j['client'] as String,
        seconds: j['seconds'] as int,
        date: DateTime.parse(j['date'] as String),
      );

  static List<TimerEntry> listFromJson(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return [];
    final List<dynamic> a = json.decode(jsonStr) as List<dynamic>;
    return a.map((e) => TimerEntry.fromJson(e as Map<String, dynamic>)).toList();
  }

  static String listToJson(List<TimerEntry> list) => json.encode(list.map((e) => e.toJson()).toList());
}
