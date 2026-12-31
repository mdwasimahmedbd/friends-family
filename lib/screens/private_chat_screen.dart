import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/chat_service.dart';
import '../services/private_message_actions.dart';
import 'call_screen.dart';

class PrivateChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUid;
  final String otherName;

  const PrivateChatScreen({
    super.key,
    required this.chatId,
    required this.otherUid,
    required this.otherName,
  });

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final ChatService _chatService = ChatService();
  final PrivateMessageActions _actions = PrivateMessageActions();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Map<String, GlobalKey> _messageKeys = {};
  final Set<String> _selected = {};
  final Set<String> _readInFlight = {};
  bool _sending = false;
  String? _error;
  String? _replyId;
  String? _replyText;
  String? _replySender;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  DateTime? _dateOf(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _time(dynamic value) {
    final date = _dateOf(value);
    if (date == null) return '';
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
  }

  String _dayLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  void _markIncomingMessageRead(String messageId) {
    if (!_readInFlight.add(messageId)) return;
    _actions
        .markRead(chatId: widget.chatId, messageId: messageId)
        .catchError((_) {
          _readInFlight.remove(messageId);
        });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      if (_replyId != null) {
        await _actions.sendReply(
          chatId: widget.chatId,
          text: text,
          replyToMessageId: _replyId!,
          replyToText: _replyText ?? '',
          replyToSenderId: _replySender ?? '',
        );
      } else {
        await _chatService.sendText(chatId: widget.chatId, text: text);
      }
      _messageController.clear();
      if (mounted) {
        setState(() {
          _replyId = null;
          _replyText = null;
          _replySender = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Message could not be sent: $e');
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _beginReply(String id, Map<String, dynamic> data) {
    setState(() {
      _replyId = id;
      _replyText = data['text'] as String? ?? '';
      _replySender = data['senderId'] as String? ?? '';
      _selected.clear();
    });
  }

  Future<void> _jumpToMessage(String id) async {
    final key = _messageKeys[id];
    if (key?.currentContext != null) {
      await Scrollable.ensureVisible(
        key!.currentContext!,
        duration: const Duration(milliseconds: 350),
        alignment: 0.35,
      );
      return;
    }
    final snapshot = await _chatService.messages(widget.chatId).first;
    final index = snapshot.docs.indexWhere((doc) => doc.id == id);
    if (index >= 0 && _scrollController.hasClients) {
      await _scrollController.animateTo(
        (index * 96).toDouble(),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _editMessage(String id, String oldText) async {
    final controller = TextEditingController(text: oldText);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit message'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 4000,
          minLines: 1,
          maxLines: 5,
          decoration: const InputDecoration(hintText: 'Message'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null || result.trim().isEmpty) return;
    await _actions.editMessage(
      chatId: widget.chatId,
      messageId: id,
      text: result,
    );
  }

  Future<void> _showMessageInfo(Map<String, dynamic> data) async {
    final delivered = List<String>.from(data['deliveredTo'] ?? const []);
    final read = List<String>.from(data['readBy'] ?? const []);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Message info',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            Text('Sent: ${_time(data['createdAt'])}'),
            const SizedBox(height: 8),
            Text('Delivered: ${delivered.contains(widget.otherUid) ? 'Yes' : 'Not yet'}'),
            const SizedBox(height: 8),
            Text('Read: ${read.contains(widget.otherUid) ? 'Yes' : 'Not yet'}'),
            const SizedBox(height: 8),
            Text('Sender ID: ${data['senderId'] ?? ''}',
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }

  Future<void> _forwardToChat(String messageId) async {
    final targetId = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forward to'),
        content: SizedBox(
          width: double.maxFinite,
          height: 320,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _chatService.myChats(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final chats = snapshot.data!.docs
                  .where((doc) => doc.id != widget.chatId)
                  .toList();
              if (chats.isEmpty) return const Center(child: Text('No other chats found.'));
              return ListView.builder(
                itemCount: chats.length,
                itemBuilder: (context, index) {
                  final chat = chats[index];
                  final data = chat.data();
                  final title = data['type'] == 'group'
                      ? (data['name'] as String? ?? 'Group')
                      : 'Private chat';
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.chat_bubble_outline)),
                    title: Text(title),
                    onTap: () => Navigator.pop(context, chat.id),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (targetId == null) return;
    await _actions.forwardText(
      sourceChatId: widget.chatId,
      sourceMessageId: messageId,
      targetChatId: targetId,
    );
  }

  Future<void> _forwardSelected() async {
    if (_selected.isEmpty) return;
    // Use the chat's chronological order rather than selection tap order.
    final snapshot = await _chatService.messages(widget.chatId).first;
    final ids = snapshot.docs
        .where((doc) => _selected.contains(doc.id))
        .map((doc) => doc.id)
        .toList()
        .reversed
        .toList();
    if (ids.isEmpty) return;
    final targetId = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Forward to'),
        content: SizedBox(
          width: double.maxFinite,
          height: 320,
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _chatService.myChats(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final chats = snapshot.data!.docs.where((d) => d.id != widget.chatId).toList();
              if (chats.isEmpty) return const Center(child: Text('No other chats found.'));
              return ListView(
                children: chats.map((chat) => ListTile(
                  title: Text(chat.data()['name'] as String? ?? 'Private chat'),
                  onTap: () => Navigator.pop(context, chat.id),
                )).toList(),
              );
            },
          ),
        ),
      ),
    );
    if (targetId == null) return;
    for (final id in ids) {
      await _actions.forwardText(
        sourceChatId: widget.chatId,
        sourceMessageId: id,
        targetChatId: targetId,
      );
    }
    if (mounted) setState(() => _selected.clear());
  }

  Future<void> _deleteSelected() async {
    final ids = _selected.toList();
    for (final id in ids) {
      await _actions.deleteForMe(chatId: widget.chatId, messageId: id);
    }
    if (mounted) setState(() => _selected.clear());
  }

  Future<void> _showMessageActions(
      String id, Map<String, dynamic> data, bool isMine) async {
    if (_selected.isNotEmpty) {
      setState(() {
        if (!_selected.add(id)) _selected.remove(id);
      });
      return;
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply'),
              onTap: () => Navigator.pop(context, 'reply'),
            ),
            if (isMine && data['deletedForEveryone'] != true)
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit'),
                onTap: () => Navigator.pop(context, 'edit'),
              ),
            ListTile(
              leading: const Icon(Icons.push_pin_outlined),
              title: Text(data['pinnedAt'] == null ? 'Pin message' : 'Unpin message'),
              onTap: () => Navigator.pop(context, 'pin'),
            ),
            ListTile(
              leading: const Icon(Icons.forward),
              title: const Text('Forward'),
              onTap: () => Navigator.pop(context, 'forward'),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Message info'),
              onTap: () => Navigator.pop(context, 'info'),
            ),
            ListTile(
              leading: const Icon(Icons.check_box_outlined),
              title: const Text('Select'),
              onTap: () => Navigator.pop(context, 'select'),
            ),
            if (isMine)
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined),
                title: const Text('Delete for everyone'),
                onTap: () => Navigator.pop(context, 'everyone'),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete for me'),
              onTap: () => Navigator.pop(context, 'me'),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
              child: Wrap(
                spacing: 14,
                children: ['👍', '❤️', '😂', '😮', '😢', '🙏'].map((emoji) =>
                  InkWell(
                    onTap: () => Navigator.pop(context, 'react:$emoji'),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(emoji, style: const TextStyle(fontSize: 25)),
                    ),
                  )).toList(),
              ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'reply':
        _beginReply(id, data);
        break;
      case 'edit':
        await _editMessage(id, data['text'] as String? ?? '');
        break;
      case 'pin':
        await _actions.setPinned(
          chatId: widget.chatId,
          messageId: id,
          pinned: data['pinnedAt'] == null,
        );
        break;
      case 'forward':
        await _forwardToChat(id);
        break;
      case 'info':
        await _showMessageInfo(data);
        break;
      case 'select':
        setState(() => _selected.add(id));
        break;
      case 'everyone':
        await _actions.deleteForEveryone(chatId: widget.chatId, messageId: id);
        break;
      case 'me':
        await _actions.deleteForMe(chatId: widget.chatId, messageId: id);
        break;
      default:
        if (action.startsWith('react:')) {
          await _actions.toggleReaction(
            chatId: widget.chatId,
            messageId: id,
            emoji: action.substring(6),
          );
        }
    }
  }

  Widget _reactionRow(String messageId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _actions.reactions(chatId: widget.chatId, messageId: messageId),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }
        final counts = <String, int>{};
        for (final doc in snapshot.data!.docs) {
          final emoji = doc.data()['emoji'] as String? ?? '';
          if (emoji.isNotEmpty) counts[emoji] = (counts[emoji] ?? 0) + 1;
        }
        return Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Wrap(
            spacing: 4,
            children: counts.entries.map((entry) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('${entry.key} ${entry.value}', style: const TextStyle(fontSize: 12)),
            )).toList(),
          ),
        );
      },
    );
  }

  Widget _messageBubble(String id, Map<String, dynamic> data) {
    final isMine = data['senderId'] == _chatService.currentUid;
    final text = data['text'] as String? ?? '';
    final deleted = data['deletedForEveryone'] == true;
    final isSelected = _selected.contains(id);
    final replyId = data['replyToMessageId'] as String?;
    final replyText = data['replyToText'] as String?;
    final delivered = List<String>.from(data['deliveredTo'] ?? const []);
    final read = List<String>.from(data['readBy'] ?? const []);
    final time = _time(data['createdAt']);
    final key = _messageKeys.putIfAbsent(id, () => GlobalKey());

    return GestureDetector(
      key: key,
      onLongPress: () => _showMessageActions(id, data, isMine),
      onTap: _selected.isNotEmpty
          ? () => setState(() {
                if (!_selected.add(id)) _selected.remove(id);
              })
          : null,
      onHorizontalDragEnd: (details) {
        if (_selected.isEmpty &&
            (details.primaryVelocity ?? 0).abs() > 250) {
          _beginReply(id, data);
        }
      },
      child: Container(
        color: isSelected ? const Color(0x226757E8) : Colors.transparent,
        child: Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.78,
            ),
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: isMine ? const Color(0xFF6757E8) : const Color(0xFFEFEFF4),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (data['forwardedFrom'] != null)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: Text('↗ Forwarded',
                        style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.white70)),
                  ),
                if (replyId != null)
                  InkWell(
                    onTap: () => _jumpToMessage(replyId),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: isMine ? Colors.white.withValues(alpha: 0.16) : Colors.black.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(8),
                        border: Border(left: BorderSide(
                          color: isMine ? Colors.white70 : const Color(0xFF6757E8),
                          width: 3,
                        )),
                      ),
                      child: Text(
                        replyText ?? 'Original message',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isMine ? Colors.white70 : Colors.black54,
                        ),
                      ),
                    ),
                  ),
                Text(
                  text,
                  style: TextStyle(
                    color: isMine ? Colors.white : Colors.black87,
                    fontSize: 15,
                    fontStyle: deleted ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
                _reactionRow(id),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (data['pinnedAt'] != null)
                      Icon(Icons.push_pin, size: 12,
                          color: isMine ? Colors.white70 : Colors.black45),
                    if (data['editedAt'] != null)
                      Text('Edited · ', style: TextStyle(
                        fontSize: 10,
                        color: isMine ? Colors.white70 : Colors.black45,
                      )),
                    Text(time, style: TextStyle(
                      fontSize: 10,
                      color: isMine ? Colors.white70 : Colors.black45,
                    )),
                    if (isMine) ...[
                      const SizedBox(width: 4),
                      Icon(
                        read.contains(widget.otherUid)
                            ? Icons.done_all
                            : delivered.contains(widget.otherUid)
                                ? Icons.done_all
                                : Icons.done,
                        size: 14,
                        color: read.contains(widget.otherUid)
                            ? Colors.lightBlueAccent
                            : Colors.white70,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _selected.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => _selected.clear()),
              )
            : null,
        titleSpacing: 0,
        title: _selected.isNotEmpty
            ? Text('${_selected.length} selected')
            : Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFFE8E3FF),
                    child: Icon(Icons.person, color: Color(0xFF6757E8)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.otherName,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const Text('Private chat',
                            style: TextStyle(fontSize: 11, color: Colors.black54)),
                      ],
                    ),
                  ),
                ],
              ),
        actions: _selected.isNotEmpty
            ? [
                IconButton(
                  tooltip: 'Forward selected',
                  onPressed: _forwardSelected,
                  icon: const Icon(Icons.forward),
                ),
                IconButton(
                  tooltip: 'Delete selected for me',
                  onPressed: _deleteSelected,
                  icon: const Icon(Icons.delete_outline),
                ),
              ]
            : [
                IconButton(
                  tooltip: 'Audio call',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CallScreen(
                      peerId: widget.otherUid,
                      peerName: widget.otherName,
                      type: 'audio',
                    ),
                  )),
                  icon: const Icon(Icons.call),
                ),
                IconButton(
                  tooltip: 'Video call',
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => CallScreen(
                      peerId: widget.otherUid,
                      peerName: widget.otherName,
                      type: 'video',
                    ),
                  )),
                  icon: const Icon(Icons.videocam_outlined),
                ),
              ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _chatService.messages(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Could not load messages.'));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data?.docs ?? [];
                final visible = messages.where((doc) {
                  final data = doc.data();
                  final hidden = List<String>.from(data['deletedFor'] ?? const []);
                  return !hidden.contains(_chatService.currentUid);
                }).toList();

                // Mark incoming messages read while this conversation is open.
                for (final doc in visible) {
                  if (doc.data()['senderId'] != _chatService.currentUid &&
                      !List<String>.from(doc.data()['readBy'] ?? const [])
                          .contains(_chatService.currentUid)) {
                    _markIncomingMessageRead(doc.id);
                  }
                }

                if (visible.isEmpty) {
                  return const Center(child: Text('Say hello and start your conversation 👋'));
                }
                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final doc = visible[index];
                    final date = _dateOf(doc.data()['createdAt']);
                    final children = <Widget>[_messageBubble(doc.id, doc.data())];
                    if (date != null) {
                      final nextDate = index + 1 < visible.length
                          ? _dateOf(visible[index + 1].data()['createdAt'])
                          : null;
                      if (nextDate == null ||
                          date.year != nextDate.year ||
                          date.month != nextDate.month ||
                          date.day != nextDate.day) {
                        children.add(Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8E3FF),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(_dayLabel(date),
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF5143B8))),
                            ),
                          ),
                        ));
                      }
                    }
                    return Column(children: children);
                  },
                );
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 12)),
            ),
          if (_replyId != null)
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
              color: const Color(0xFFF0EDFF),
              child: Row(
                children: [
                  const Icon(Icons.reply, color: Color(0xFF6757E8)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Replying to message',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        Text(_replyText ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _replyId = null;
                      _replyText = null;
                      _replySender = null;
                    }),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 4000,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Write a message...',
                        counterText: '',
                        filled: true,
                        fillColor: const Color(0xFFF2F1F8),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _sendMessage,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF6757E8),
                      foregroundColor: Colors.white,
                    ),
                    icon: _sending
                        ? const SizedBox(
                            width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
