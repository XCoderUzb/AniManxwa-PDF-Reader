import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const AniManxwaApp());
}

class AniManxwaApp extends StatelessWidget {
  const AniManxwaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AniManxwa PDF Reader',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.deepPurple),
      home: const HomeScreen(),
    );
  }
}
