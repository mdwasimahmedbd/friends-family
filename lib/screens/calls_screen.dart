import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/call_service.dart';
import 'call_screen.dart';

class CallsScreen extends StatelessWidget {
  const CallsScreen({super.key});

  static const Color _purple = Color(0xFF6757E8);

  @override
  Widget build(BuildContext context) {
    final callService = CallService();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Calls',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
            stream: callService.watchIncomingCalls(),
            builder: (context, snapshot) {
              final incoming = snapshot.data ?? [];
              if (incoming.isEmpty) return const SizedBox.shrink();

              return Column(
                children: incoming.map((call) {
                  final data = call.data();
                  final callerId = data['callerId']?.toString() ?? 'Unknown';
                  final isVideo = data['type'] == 'video';

                  return Card(
                    margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.call_received, color: _purple),
                      ),
                      title: const Text(
                        'Incoming call',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${isVideo ? 'Video' : 'Audio'} call • $callerId',
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          IconButton(
                            tooltip: 'Reject',
                            onPressed: () async {
                              try {
                                await callService.rejectCall(call.id);
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Reject failed: $e')),
                                  );
                                }
                              }
                            },
                            icon: const Icon(Icons.call_end, color: Colors.red),
                          ),
                          IconButton(
                            tooltip: 'Accept',
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CallScreen(
                                    peerId: callerId,
                                    peerName: callerId,
                                    type: isVideo ? 'video' : 'audio',
                                    incomingCallId: call.id,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.call, color: Colors.green),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          Expanded(
            child: StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
        stream: callService.watchCallHistory(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Could not load call history.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final calls = snapshot.data ?? [];

          if (calls.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.call_outlined,
                      size: 58,
                      color: Colors.black26,
                    ),
                    SizedBox(height: 14),
                    Text(
                      'No calls yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Your audio and video call history will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: calls.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1,
              indent: 72,
            ),
            itemBuilder: (context, index) {
              final data = calls[index].data();
              final uid = FirebaseAuth.instance.currentUser?.uid;

              final isOutgoing = data['callerId'] == uid;
              final isVideo = data['type'] == 'video';
              final status = data['status']?.toString() ?? 'unknown';

              final otherUid = isOutgoing
                  ? data['calleeId']?.toString() ?? ''
                  : data['callerId']?.toString() ?? '';

              final timestamp = data['createdAt'] as Timestamp?;
              final date = timestamp?.toDate();

              final statusText = switch (status) {
                'ringing' => 'Ringing',
                'accepted' => 'Accepted',
                'rejected' => 'Rejected',
                'ended' => 'Ended',
                'missed' => 'Missed',
                _ => status,
              };

              final statusColor = switch (status) {
                'rejected' || 'missed' => Colors.red,
                'accepted' => Colors.green,
                _ => Colors.black54,
              };

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: _purple.withValues(alpha: 0.12),
                  child: Icon(
                    isVideo ? Icons.videocam_outlined : Icons.call_outlined,
                    color: _purple,
                  ),
                ),
                title: Text(
                  otherUid.isEmpty
                      ? 'Unknown user'
                      : '${otherUid.substring(0, otherUid.length > 12 ? 12 : otherUid.length)}${otherUid.length > 12 ? '…' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Row(
                  children: [
                    Icon(
                      isOutgoing ? Icons.call_made : Icons.call_received,
                      size: 15,
                      color: statusColor,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$statusText${date == null ? '' : ' • ${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'}',
                      style: TextStyle(color: statusColor, fontSize: 12),
                    ),
                  ],
                ),
                trailing: Text(
                  isVideo ? 'Video' : 'Audio',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              );
            },
          );
        },
          ),
          ),
        ],
      ),
    );
  }
}
