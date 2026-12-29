import 'package:flutter/material.dart';

class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Calls', style: TextStyle(fontWeight: FontWeight.bold))),
    body: const Center(child: Padding(
      padding: EdgeInsets.all(24),
      child: Text('Your recent audio and video calls will appear here after call signaling is connected.',
        textAlign: TextAlign.center, style: TextStyle(color: Colors.black54)),
    )),
  );
}
