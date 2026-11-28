import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';

class AdsService {
  static final _fs = FirebaseFirestore.instance;
  static final _storage = FirebaseStorage.instance;

  static Future<Directory> _adsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/ads');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  /// Internetga ulangan payt chaqiriladi.
  static Future<void> sync() async {
    final snap = await _fs
        .collection('ads')
        .where('active', isEqualTo: true)
        .get();
    final active = {for (final d in snap.docs) d.id: d.data()};

    final dir = await _adsDir();

    // 1) Yetishmayotgan reklama rasmlarini yuklash
    for (final entry in active.entries) {
      final file = File('${dir.path}/${entry.key}.jpg');
      if (file.existsSync()) continue; // oldin mavjud bo'lsa — tegmaymiz
      final bytes =
          await _storage.ref(entry.value['storagePath'] as String).getData();
      if (bytes != null) file.writeAsBytesSync(bytes);
    }

    // 2) Faol ro'yxatdan chiqqanlarini ilovadan o'chirish
    for (final f in dir.listSync()) {
      final id = f.path.split('/').last.replaceAll('.jpg', '');
      if (!active.containsKey(id)) f.deleteSync();
    }
  }

  /// Offline ko'rsatish uchun mahalliy reklama fayllari.
  static Future<List<File>> localAds() async {
    final dir = await _adsDir();
    return dir.listSync().whereType<File>().toList();
  }
}
