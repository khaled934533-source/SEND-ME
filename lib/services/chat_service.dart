import 'package:cloud_firestore/cloud_firestore.dart';

class ChatService {
  ChatService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchUserChats(String uid) {
    return _db
        .collection('chats')
        .where('members', arrayContains: uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(String chatId) {
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('createdAt')
        .snapshots();
  }

  Future<void> sendTextMessage({
    required String chatId,
    required String senderId,
    required String text,
  }) async {
    final value = text.trim();
    if (value.isEmpty) return;

    final chat = _db.collection('chats').doc(chatId);
    final message = chat.collection('messages').doc();
    final batch = _db.batch();

    batch.set(message, {
      'senderId': senderId,
      'type': 'text',
      'text': value,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(chat, {
      'lastMessage': value,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();
  }

  Future<String> createDirectChat({
    required String currentUid,
    required String otherUid,
  }) async {
    final members = [currentUid, otherUid]..sort();
    final query = await _db
        .collection('chats')
        .where('members', isEqualTo: members)
        .limit(1)
        .get();

    if (query.docs.isNotEmpty) return query.docs.first.id;

    final doc = await _db.collection('chats').add({
      'members': members,
      'type': 'direct',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'lastMessage': '',
    });
    return doc.id;
  }
}
