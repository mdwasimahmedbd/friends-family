import 'package:flutter/material.dart';
import '../widgets/ad_placeholder.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile', style: TextStyle(fontWeight: FontWeight.bold))),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const SizedBox(height: 10),
      const Center(child: CircleAvatar(radius: 44, backgroundColor: Color(0xFFE8E3FF),
        child: Icon(Icons.person, size: 48, color: Color(0xFF6757E8)))),
      const SizedBox(height: 12),
      const Center(child: Text('Your Name', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      const Center(child: Text('@your_username', style: TextStyle(color: Colors.black54))),
      const AdPlaceholder('Profile banner ad placement'),
      for (final item in ['Edit profile', 'Privacy and security', 'Notifications', 'Settings', 'Help and support'])
        ListTile(leading: const Icon(Icons.chevron_right), title: Text(item)),
    ]),
  );
}
