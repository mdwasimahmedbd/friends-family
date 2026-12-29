import 'package:flutter/material.dart';
import '../widgets/ad_placeholder.dart';

class ChatsScreen extends StatelessWidget {
  const ChatsScreen({super.key});
  static const names = ['Alex Morgan', 'Sarah Wilson', 'Family Group', 'Daniel Lee', 'Mia Chen'];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chats', style: TextStyle(fontWeight: FontWeight.bold))),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      TextField(decoration: InputDecoration(
        hintText: 'Search chats', prefixIcon: const Icon(Icons.search),
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
      )),
      const SizedBox(height: 12),
      for (var i = 0; i < names.length; i++) ...[
        ListTile(
          leading: CircleAvatar(backgroundColor: const Color(0xFFE8E3FF),
            child: Text(names[i].substring(0, 1), style: const TextStyle(color: Color(0xFF6757E8)))),
          title: Text(names[i], style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Messages will appear here'),
          trailing: const Text('Now', style: TextStyle(fontSize: 11, color: Colors.black45)),
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Connect Firestore chat backend to enable messaging.'))),
        ),
        if (i == 2) const AdPlaceholder('Native ad placement between chat rows'),
      ],
    ]),
  );
}
