import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/quran_provider.dart';
import 'screens/surahs_screen.dart';

void main() {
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