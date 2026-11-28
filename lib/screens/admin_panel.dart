import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class AdminPanelScreen extends StatelessWidget {
  const AdminPanelScreen({super.key});

  Future<void> _addAd(BuildContext context) async {
    final res = await FilePicker.platform
        .pickFiles(type: FileType.image);
    if (res?.files.single.path == null) return;
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final titleCtrl = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reklama nomi'),
        content: TextField(controller: titleCtrl),
        actions: [FilledButton(
            onPressed: () => Navigator.pop(context, titleCtrl.text),
            child: const Text('Saqlash'))],
      ),
    );
    if (title == null || title.isEmpty) return;
    final storagePath = 'ads/$id.jpg';
    await FirebaseStorage.instance
        .ref(storagePath)
        .putFile(File(res!.files.single.path!));
    await FirebaseFirestore.instance.collection('ads').doc(id).set({
      'title': title,
      'storagePath': storagePath,
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final fs = FirebaseFirestore.instance;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: const Text('Admin panel'), bottom:
            const TabBar(tabs: [Tab(text: 'Statistika'), Tab(text: 'Reklamalar')])),
        body: TabBarView(children: [
          // --- STATISTIKA ---
          ListView(
            padding: const EdgeInsets.all(12),
            children: [
              StreamBuilder<DocumentSnapshot>(
                stream: fs.doc('stats/total').snapshots(),
                builder: (_, s) => Card(child: ListTile(
                  title: const Text('Jami reklama ko\'rildi'),
                  trailing: Text('${(s.data?['views'] ?? 0)}',
                      style: const TextStyle(fontSize: 22)),
                )),
              ),
              const SizedBox(height: 8),
              const Text('Kunlik:', style: TextStyle(fontWeight: FontWeight.bold)),
              StreamBuilder<QuerySnapshot>(
                stream: fs.collection('stats_daily')
                    .orderBy(FieldPath.documentId, descending: true)
                    .limit(14).snapshots(),
                builder: (_, s) => Column(children: (s.data?.docs ?? [])
                    .map((d) => ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: Text(d.id),
                        trailing: Text('${d['views'] ?? 0}')))
                    .toList()),
              ),
              const SizedBox(height: 8),
              const Text('Reklama bo\'yicha:', style: TextStyle(fontWeight: FontWeight.bold)),
              StreamBuilder<QuerySnapshot>(
                stream: fs.collection('ad_stats').snapshots(),
                builder: (_, s) => Column(children: (s.data?.docs ?? [])
                    .map((d) => ListTile(
                        leading: const Icon(Icons.ads_click),
                        title: Text(d['title'] ?? d.id),
                        trailing: Text('${d['views'] ?? 0}')))
                    .toList()),
              ),
            ],
          ),
          // --- REKLAMALAR ---
          Stack(children: [
            StreamBuilder<QuerySnapshot>(
              stream: fs.collection('ads').snapshots(),
              builder: (_, s) => ListView(children: (s.data?.docs ?? []).map((d) {
                final data = d.data() as Map<String, dynamic>;
                return ListTile(
                  leading: const Icon(Icons.image),
                  title: Text(data['title'] ?? ''),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Switch(
                        value: data['active'] ?? false,
                        onChanged: (v) =>
                            d.reference.update({'active': v})),
                    IconButton(
                        icon: const Icon(Icons.delete),
                        onPressed: () async {
                          try {
                            await FirebaseStorage.instance
                                .ref(data['storagePath']).delete();
                          } catch (_) {}
                          d.reference.delete();
                        }),
                  ]),
                );
              }).toList()),
            ),
            Positioned(
              right: 16, bottom: 16,
              child: FloatingActionButton(
                  onPressed: () => _addAd(context),
                  child: const Icon(Icons.add)),
            ),
          ]),
        ]),
      ),
    );
  }
}
