import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StatsService {
  static final _fs = FirebaseFirestore.instance;
  static const _key = 'view_queue';

  static Future<String> deviceId() async {
    final info = await DeviceInfoPlugin().androidInfo;
    return info.id; // qurilmaning noyob identifikatori
  }

  static Future<void> logView(String adId, String title) async {
    final sp = await SharedPreferences.getInstance();
    final list = sp.getStringList(_key) ?? [];
    list.add(jsonEncode({
      'adId': adId,
      'title': title,
      'ts': DateTime.now().millisecondsSinceEpoch,
    }));
    await sp.setStringList(_key);
  }

  static Future<bool> isOnline() async {
    final r = await Connectivity().checkConnectivity();
    return !r.contains(ConnectivityResult.none);
  }

  /// Internet bor bo'lsa navbatni hisoblagichlarga yuboradi.
  static Future<void> flush() async {
    if (!await isOnline()) return;
    final sp = await SharedPreferences.getInstance();
    final list = sp.getStringList(_key);
    if (list == null || list.isEmpty) return;

    final batch = _fs.batch();
    for (final raw in list) {
      final e = jsonDecode(raw) as Map<String, dynamic>;
      final day = DateFormat('yyyy-MM-dd').format(
          DateTime.fromMillisecondsSinceEpoch(e['ts']));
      batch.set(_fs.doc('stats/total'),
          {'views': FieldValue.increment(1)}, SetOptions(merge: true));
      batch.set(_fs.doc('stats_daily/$day'),
          {'views': FieldValue.increment(1)}, SetOptions(merge: true));
      batch.set(_fs.doc('ad_stats/${e['adId']}'),
          {'views': FieldValue.increment(1), 'title': e['title']},
          SetOptions(merge: true));
    }
    await batch.commit();
    await sp.remove(_key);
  }
}
