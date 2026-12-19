import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/quran_provider.dart';
import 'screens/surahs_screen.dart';

Future<void> main() async {
  // Required before calling any plugin code before runApp
  WidgetsFlutterBinding.ensureInitialized();

  // Connect the app to the hifz-partner Firebase project
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    // Makes QuranProvider available to every screen below it
    ChangeNotifierProvider(
      create: (_) => QuranProvider(),
      child: const HifzPartnerApp(),
    ),
  );
}

class HifzPartnerApp extends StatelessWidget {
  const HifzPartnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hifz Partner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const SurahsScreen(),
    );
  }
}