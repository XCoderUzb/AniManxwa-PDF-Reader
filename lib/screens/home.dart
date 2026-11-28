import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../services/ads_service.dart';
import '../services/stats_service.dart';
import '../services/admin_service.dart';
import 'pdf_viewer.dart';
import 'admin_panel.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  List<File> _pdfs = [];

  Future<Directory> get _pdfDir async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/pdfs');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  }

  Future<void> _loadPdfs() async {
    final dir = await _pdfDir;
    setState(() => _pdfs =
        dir.listSync().whereType<File>().where((f) =>
            f.path.toLowerCase().endsWith('.pdf')).toList()
          ..sort((a, b) => b.path.compareTo(a.path)));
  }

  @override
  void initState() {
    super.initState();
    _startup();
    Connectivity().onConnectivityChanged.listen((r) async {
      if (!r.contains(ConnectivityResult.none)) {
        await AdsService.sync();
        await StatsService.flush();
      }
    });
  }

  Future<void> _startup() async {
    if (await StatsService.isOnline()) {
      await AdsService.sync();
      await StatsService.flush();
    }
    await _loadPdfs();
    if (mounted) await _maybeShowAd();
  }

  /// Ilova ochilganda bitta reklama ko'rsatiladi va ko'rildi deb yoziladi.
  Future<void> _maybeShowAd() async {
    final ads = await AdsService.localAds();
    if (ads.isEmpty || !mounted) return;
    final ad = ads[Random().nextInt(ads.length)];
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: GestureDetector(
          onTap: () {
            StatsService.logView(ad.path.split('/').last.replaceAll('.jpg', ''), 'reklama');
            Navigator.pop(context);
          },
          child: Center(child: Image.file(ad, fit: BoxFit.contain)),
        ),
      ),
    );
  }

  Future<void> _addPdf() async {
    final res = await FilePicker.platform.pickFiles(
        type: FileType.custom, allowedExtensions: ['pdf']);
    if (res?.files.single.path == null) return;
    final src = File(res!.files.single.path!);
    final dir = await _pdfDir;
    await src.copy('${dir.path}/${src.path.split('/').last}');
    await _loadPdfs();
  }

  @override
  Widget build(BuildContext context) {
    final body = _tab == 0
        ? Scaffold(
            appBar: AppBar(title: const Text('AniManxwa PDF Reader')),
            floatingActionButton: FloatingActionButton(
                onPressed: _addPdf, child: const Icon(Icons.add)),
            body: _pdfs.isEmpty
                ? const Center(child: Text('PDF qo\'shish uchun + bosing'))
                : ListView.builder(
                    itemCount: _pdfs.length,
                    itemBuilder: (_, i) => ListTile(
                      leading: const Icon(Icons.picture_as_pdf),
                      title: Text(_pdfs[i].path.split('/').last),
                      onTap: () => Navigator.push(context,
                          MaterialPageRoute(builder: (_) =>
                              PdfViewerScreen(file: _pdfs[i]))),
                      onLongPress: () {
                        _pdfs[i].deleteSync();
                        _loadPdfs();
                      },
                    ),
                  ),
          )
        : _ProfileTab(onAdminEnter: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AdminPanelScreen())));

    return Scaffold(
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.menu_book), label: 'Kutubxona'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

/// Profil sahifasi: rasmga IKKI MARTA bosilsa admin paroli so'raladi.
class _ProfileTab extends StatelessWidget {
  final VoidCallback onAdminEnter;
  const _ProfileTab({required this.onAdminEnter});

  Future<void> _askPassword(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Admin kirish'),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'Parol'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Bekor')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
              child: const Text('Kirish')),
        ],
      ),
    );
    if (ok != true) return;
    final error = await AdminService.login(ctrl.text.trim());
    if (!context.mounted) return;
    if (error == null) {
      onAdminEnter();
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onDoubleTap: () => _askPassword(context),
            child: CircleAvatar(
              radius: 48,
              backgroundImage: AssetImage('assets/avatar.png'),
            ),
          ),
          const SizedBox(height: 12),
          const Text('AniManxwa PDF Reader'),
          const SizedBox(height: 4),
          Text('Admin kirish: rasmga 2 marta bosing',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
