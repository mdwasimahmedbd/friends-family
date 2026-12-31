import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/app_shell.dart';
import 'services/profile_service.dart';
import 'services/ad_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'AIzaSyDxgboFxlapturf2S5apShPUQ4cQKYEzfw',
      appId: '1:665545594415:android:2a49e25bb9958f282f98da',
      messagingSenderId: '665545594415',
      projectId: 'friends-family-27a35',
      storageBucket: 'friends-family-27a35.firebasestorage.app',
    ),
  );

  // Initialize Google Mobile Ads without blocking app startup.
  try {
    await AdService.initialize();
  } catch (e) {
    debugPrint('AdMob initialization failed: $e');
  }

  // Silently create a persistent guest session; no login screen.
  try {
    final auth = FirebaseAuth.instance;
    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }

    // Create the Firestore profile for a new guest.
    await ProfileService().ensureProfileExists();
  } catch (e) {
    debugPrint('Guest authentication failed: $e');
  }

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
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F7FC),
          elevation: 0,
        ),
      ),
      home: const AppShell(),
    );
  }
}
