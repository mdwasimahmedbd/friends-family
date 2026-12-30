import 'package:flutter/material.dart';
import '../widgets/ad_placeholder.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text("Friend's & Family", style: TextStyle(fontWeight: FontWeight.w800))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFEDE9FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF6757E8)),
        ),
        child: const Row(children: [
          Icon(Icons.verified, color: Color(0xFF6757E8)),
          SizedBox(width: 10),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('NEW TEST VERSION 1.0.4',
                style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF6757E8))),
              SizedBox(height: 4),
              Text('Firebase Disabled - UI Test',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          )),
        ]),
      ),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF6757E8), Color(0xFF9B72F2)]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Stay close, wherever you are 💜',
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 8),
          Text('Message, call and share moments with your people.',
            style: TextStyle(color: Colors.white70)),
        ]),
      ),
      const AdPlaceholder('Home banner ad placement'),
      const SizedBox(height: 16),
      const Text('Quick actions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      const Wrap(spacing: 10, runSpacing: 10, children: [
        _ActionChip(Icons.chat, 'New chat'),
        _ActionChip(Icons.call, 'Audio call'),
        _ActionChip(Icons.video_call, 'Video call'),
        _ActionChip(Icons.add_a_photo, 'Add story'),
      ]),
      const SizedBox(height: 24),
      const Text('Your space', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Your chats, stories and calls will appear here after backend setup.',
        style: TextStyle(color: Colors.black54)),
    ]),
  );
}

class _ActionChip extends StatelessWidget {
  final IconData icon; final String label;
  const _ActionChip(this.icon, this.label);
  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, color: const Color(0xFF6757E8)),
    label: Text(label),
    backgroundColor: Colors.white,
    side: BorderSide.none,
  );
}
