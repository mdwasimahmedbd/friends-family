import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'screens/app_shell.dart';
import 'services/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  runApp(const FriendsFamilyApp());
}

class FriendsFamilyApp extends StatelessWidget {
  const FriendsFamilyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFF6757E8);
    return MaterialApp(
      title: "Friend's & Family",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: brand),
        scaffoldBackgroundColor: const Color(0xFFF7F7FC),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF7F7FC), elevation: 0),
      ),
      home: const AppShell(),
    );
  }
}
