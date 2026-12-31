import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'notification_service.dart';

/// Firestore-backed actions for text messages in private and group chats.
/// Voice/audio recording is intentionally not part of this service.
class PrivateMessageActions {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _uid {
    final value = _auth.currentUser?.uid;
    if (value == null) throw StateError('User is not authenticated.');
    return value;
  }

  CollectionReference<Map<String, dynamic>> _messages(String chatId) =>
      _db.collection('chats').doc(chatId).collection('messages');

  Future<void> editMessage({
    required String chatId,
    required String messageId,
    required String text,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 4000) {
      throw ArgumentError('Message must contain 1–4000 characters.');
    }
    final ref = _messages(chatId).doc(messageId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw StateError('Message no longer exists.');
      final data = snap.data()!;
      if (data['senderId'] != _uid || data['deletedForEveryone'] == true) {
        throw StateError('Only your active messages can be edited.');
      }
      tx.update(ref, {
        'text': clean,
        'editedAt': FieldValue.serverTimestamp(),
        'editedBy': _uid,
      });
    });
  }

  Future<void> setPinned({
    required String chatId,
    required String messageId,
    required bool pinned,
  }) async {
    await _messages(chatId).doc(messageId).update({
      'pinnedAt': pinned ? FieldValue.serverTimestamp() : FieldValue.delete(),
      'pinnedBy': pinned ? _uid : FieldValue.delete(),
    });
  }

  Future<void> deleteForMe({
    required String chatId,
    required String messageId,
  }) async {
    await _messages(chatId).doc(messageId).update({
      'deletedFor': FieldValue.arrayUnion([_uid]),
    });
  }

  Future<void> deleteForEveryone({
    required String chatId,
    required String messageId,
  }) async {
    final ref = _messages(chatId).doc(messageId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw StateError('Message no longer exists.');
      if (snap.data()?['senderId'] != _uid) {
        throw StateError('Only the sender can delete for everyone.');
      }
      tx.update(ref, {
        'text': 'This message was deleted',
        'deletedForEveryone': true,
        'deletedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> markDelivered({
    required String chatId,
    required String messageId,
  }) async {
    await _messages(chatId).doc(messageId).update({
      'deliveredTo': FieldValue.arrayUnion([_uid]),
    });
  }

  Future<void> markRead({
    required String chatId,
    required String messageId,
  }) async {
    final ref = _messages(chatId).doc(messageId);
    await ref.update({
      'deliveredTo': FieldValue.arrayUnion([_uid]),
      'readBy': FieldValue.arrayUnion([_uid]),
    });
  }

  Future<void> toggleReaction({
    required String chatId,
    required String messageId,
    required String emoji,
  }) async {
    if (emoji.isEmpty || emoji.length > 16) {
      throw ArgumentError('Invalid reaction.');
    }
    final ref = _messages(chatId).doc(messageId)
        .collection('reactions').doc(_uid);
    final snap = await ref.get();
    if (snap.exists && snap.data()?['emoji'] == emoji) {
      await ref.delete();
    } else {
      await ref.set({
        'uid': _uid,
        'emoji': emoji,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> reactions({
    required String chatId,
    required String messageId,
  }) =>
      _messages(chatId).doc(messageId).collection('reactions').snapshots();

  Future<String> forwardText({
    required String sourceChatId,
    required String sourceMessageId,
    required String targetChatId,
  }) async {
    final source = await _messages(sourceChatId).doc(sourceMessageId).get();
    if (!source.exists) throw StateError('Original message not found.');
    final data = source.data()!;
    final text = (data['text'] as String? ?? '').trim();
    if (text.isEmpty || data['deletedForEveryone'] == true) {
      throw StateError('This message cannot be forwarded.');
    }

    final targetChat = _db.collection('chats').doc(targetChatId);
    final targetSnapshot = await targetChat.get();
    if (!targetSnapshot.exists ||
        !List<String>.from(targetSnapshot.data()?['memberIds'] ?? [])
            .contains(_uid)) {
      throw StateError('You are not a member of the destination chat.');
    }

    final ref = _messages(targetChatId).doc();
    final now = FieldValue.serverTimestamp();
    await _db.runTransaction((tx) async {
      tx.set(ref, {
        'senderId': _uid,
        'type': 'text',
        'text': text,
        'createdAt': now,
        'forwardedFrom': {
          'chatId': sourceChatId,
          'messageId': sourceMessageId,
          'senderId': data['senderId'],
        },
        'deliveredTo': [_uid],
        'readBy': [_uid],
      });
      tx.update(targetChat, {
        'lastMessage': text,
        'lastMessageAt': now,
        'lastSenderId': _uid,
        'updatedAt': now,
      });
    });
    await NotificationService.instance.notifyMessage(
      chatId: targetChatId,
      messageId: ref.id,
    );
    return ref.id;
  }

  Future<void> sendReply({
    required String chatId,
    required String text,
    required String replyToMessageId,
    required String replyToText,
    required String replyToSenderId,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 4000) return;
    final chatRef = _db.collection('chats').doc(chatId);
    final messageRef = _messages(chatId).doc();
    final now = FieldValue.serverTimestamp();
    await _db.runTransaction((tx) async {
      final chat = await tx.get(chatRef);
      if (!chat.exists ||
          !List<String>.from(chat.data()?['memberIds'] ?? []).contains(_uid)) {
        throw StateError('You are not a member of this chat.');
      }
      tx.set(messageRef, {
        'senderId': _uid,
        'type': 'text',
        'text': clean,
        'createdAt': now,
        'replyToMessageId': replyToMessageId,
        'replyToText': replyToText.length > 500
            ? replyToText.substring(0, 500)
            : replyToText,
        'replyToSenderId': replyToSenderId,
        'deliveredTo': [_uid],
        'readBy': [_uid],
      });
      tx.update(chatRef, {
        'lastMessage': clean,
        'lastMessageAt': now,
        'lastSenderId': _uid,
        'updatedAt': now,
      });
    });
    await NotificationService.instance.notifyMessage(
      chatId: chatId,
      messageId: messageRef.id,
    );
  }
}
