import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import '../models/timer_entry.dart';

class StorageService {
  static const String _key = 'timers';
  static const String _rateKey = 'hourly_rate_eur';

  static Future<List<TimerEntry>> loadTimers() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_key);
    return TimerEntry.listFromJson(s);
  }

  static Future<void> saveTimers(List<TimerEntry> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, TimerEntry.listToJson(list));
  }

  static Future<void> addTimer(TimerEntry entry) async {
    final list = await loadTimers();
    list.add(entry);
    await saveTimers(list);
  }

  static Future<void> deleteTimer(String id) async {
    final list = await loadTimers();
    list.removeWhere((t) => t.id == id);
    await saveTimers(list);
  }

  static Future<double> getRate() async {
    final prefs = await SharedPreferences.getInstance();
    final r = prefs.getDouble(_rateKey);
    return r ?? 30.0;
  }

  static Future<void> setRate(double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_rateKey, value);
  }
}
