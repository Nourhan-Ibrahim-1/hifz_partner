import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/app_auth_provider.dart';
import 'providers/quran_provider.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  // Required before calling any plugin code before runApp
  WidgetsFlutterBinding.ensureInitialized();

  // Connect the app to the hifz-partner Firebase project
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    // Makes both providers available to every screen
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => QuranProvider()),
        ChangeNotifierProvider(create: (_) => AppAuthProvider()),
      ],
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
      home: const AuthGate(),
    );
  }
}