import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

class AdminService {
  static final _fs = FirebaseFirestore.instance;

  /// null => muvaffaqiyat, aks holda xabar matni.
  static Future<String?> login(String password) async {
    final hash = sha256.convert(utf8.encode(password)).toString();
    final doc = await _fs.collection('config').doc('admin').get();
    final data = doc.data();
    if (data == null) return 'Admin sozlanmagan';

    if (data['passHash'] != hash) return 'Parol xato';

    final myId = await StatsService.deviceId();
    final bound = data['adminDeviceId'] as String?;

    if (bound == null || bound.isEmpty) {
      // Birinchi marta — admin shu qurilmaga biriktirildi
      await doc.reference.update({'adminDeviceId': myId});
      return null;
    }
    return bound == myId ? null : 'Admin boshqa qurilmaga biriktirilgan';
  }

  /// Qurilmani almashtirsangiz: Firestore'da adminDeviceId'ni bo'shatasiz.
  static Future<void> resetBinding() async {
    await _fs.collection('config').doc('admin')
        .set({'adminDeviceId': ''}, SetOptions(merge: true));
  }
}
