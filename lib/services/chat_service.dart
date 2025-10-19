import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/message.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Get chat room ID for two users
  String getChatRoomId(String user1Id, String user2Id) {
    // Sort user IDs to ensure consistent chat room ID
    final users = [user1Id, user2Id];
    users.sort();
    return users.join('_');
  }

  // Stream of messages for a specific chat
  Stream<List<Message>> getMessages(String currentUserId, String otherUserId) {
    final chatRoomId = getChatRoomId(currentUserId, otherUserId);
    
    return _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => Message.fromDocument(doc))
              .toList();
        });
  }

  // Send a new message
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String content,
    String? imageUrl,
  }) async {
    final chatRoomId = getChatRoomId(senderId, receiverId);
    final timestamp = DateTime.now();

    final message = Message(
      id: '', // Will be set by Firestore
      senderId: senderId,
      receiverId: receiverId,
      content: content,
      timestamp: timestamp,
      imageUrl: imageUrl,
    );

    await _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .add(message.toMap());

    // Update last message in chat room metadata
    await _firestore.collection('chats').doc(chatRoomId).set({
      'lastMessage': content,
      'lastMessageTime': Timestamp.fromDate(timestamp),
      'participants': [senderId, receiverId],
    }, SetOptions(merge: true));
  }

  // Mark messages as read
  Future<void> markMessagesAsRead(String currentUserId, String otherUserId) async {
    final chatRoomId = getChatRoomId(currentUserId, otherUserId);
    
    final querySnapshot = await _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .where('receiverId', isEqualTo: currentUserId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _firestore.batch();
    for (var doc in querySnapshot.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // Get chat rooms for a user
  Stream<List<Map<String, dynamic>>> getChatRooms(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            final participants = List<String>.from(data['participants'] as List);
            final otherUserId = participants.firstWhere((id) => id != userId);
            
            return {
              'roomId': doc.id,
              'otherUserId': otherUserId,
              'lastMessage': data['lastMessage'] as String?,
              'lastMessageTime': (data['lastMessageTime'] as Timestamp?)?.toDate(),
            };
          }).toList();
        });
  }
}