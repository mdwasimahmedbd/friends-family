import 'package:flutter/material.dart';
import 'screens/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
