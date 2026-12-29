import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore message service scaffold.
/// Apply the security rules in firebase/firestore.rules before production use.
class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<QuerySnapshot<Map<String, dynamic>>> messages(String chatId) {
    return _db.collection('chats').doc(chatId).collection('messages')
      .orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> sendText({
    required String chatId,
    required String senderId,
    required String text,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    await _db.collection('chats').doc(chatId).collection('messages').add({
      'senderId': senderId,
      'type': 'text',
      'text': clean,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
