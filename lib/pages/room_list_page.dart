
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../config/route_config.dart';
import 'package:intl/intl.dart';

class RoomListPage extends StatefulWidget {
  const RoomListPage({super.key});

  @override
  State<RoomListPage> createState() => _RoomListPageState();
}

class _RoomListPageState extends State<RoomListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  final currentUser = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isInitialized = false;

  // Initialize the chats collection if needed
  Future<void> _initializeChatsCollection() async {
    if (_isInitialized) return;
    
    try {
      // Try to get any existing chat document
      final querySnapshot = await _firestore
          .collection('chats')
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        // Create a dummy document to initialize the collection
        final dummyDoc = _firestore.collection('chats').doc();
        await dummyDoc.set({
          'initialized': true,
          'timestamp': FieldValue.serverTimestamp(),
          'participants': [currentUser!.uid],
          'lastMessageTime': FieldValue.serverTimestamp(),
        });
        // Clean up the dummy document
        await dummyDoc.delete();
      }
      _isInitialized = true;
    } catch (e) {
      print('Error initializing chats collection: $e');
      _isInitialized = true;
    }
  }

  Future<void> _ensureUserInFirestore() async {
    if (currentUser == null) return;
    
    final userDoc = await _firestore.collection('users').doc(currentUser!.uid).get();
    if (!userDoc.exists) {
      // Create user document if it doesn't exist
      final displayName = currentUser!.displayName ?? 'User';
      await _firestore.collection('users').doc(currentUser!.uid).set({
        'displayName': displayName,
        'displayName_lower': displayName.toLowerCase(),
        'email': currentUser!.email ?? '',
        'photoURL': currentUser!.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeChatsCollection();
    _ensureUserInFirestore();  // Make sure current user exists in Firestore
  }

  @override
  Widget build(BuildContext context) {
    if (currentUser == null) {
      return const Center(child: Text('Please log in to view chats'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          // Debug info button
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () async {
              final userDoc = await _firestore
                  .collection('users')
                  .doc(currentUser!.uid)
                  .get();
              
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    userDoc.exists
                        ? 'Current user in Firestore: ${userDoc.data()?['displayName'] ?? 'No name'}'
                        : 'User not in Firestore DB!'
                  ),
                  duration: const Duration(seconds: 3),
                ),
              );
            },
          ),
          // Debug button to force collection initialization
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              try {
                final doc = _firestore.collection('chats').doc('test');
                await doc.set({
                  'participants': [currentUser!.uid],
                  'lastMessageTime': FieldValue.serverTimestamp(),
                  'lastMessage': 'Test message',
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Test chat created')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error: $e')),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search username...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim();
                });
              },
            ),
          ),
          if (_searchQuery.isNotEmpty)
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('users')
                    .orderBy('displayName_lower')
                    .startAt([_searchQuery.toLowerCase()])
                    .endAt(['${_searchQuery.toLowerCase()}\uf8ff'])
                    .limit(10)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    print('Search error: ${snapshot.error}');
                    return Center(child: Text('Error searching: ${snapshot.error}'));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snapshot.data?.docs ?? [];
                  print('Search query: $_searchQuery');
                  print('Found ${docs.length} users');
                  if (docs.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off, size: 48, color: Colors.grey),
                          SizedBox(height: 16),
                          Text('No users found', style: TextStyle(color: Colors.grey)),
                          Text('Try a different name', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    );
                  }
                  return ListView(
                    children: docs.map((doc) {
                      final userId = doc.id;
                      final userName = doc['displayName'] as String? ?? 'User';
                      final photoUrl = doc['photoURL'] as String?;
                      if (userId == currentUser!.uid) return const SizedBox.shrink();
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                          child: photoUrl == null ? Text(userName[0]) : null,
                        ),
                        title: Text(userName),
                        onTap: () async {
                          try {
                            // Create or get chat room
                            final chatId = '${currentUser!.uid}_$userId'.split('_')..sort();
                            await _firestore.collection('chats').doc(chatId.join('_')).set({
                              'participants': [currentUser!.uid, userId],
                              'lastMessageTime': FieldValue.serverTimestamp(),
                              'lastMessage': 'Start chatting',
                            }, SetOptions(merge: true));
                            
                            if (!mounted) return;
                            RouteConfig.navigateToUserChat(
                              context,
                              userId,
                              userName,
                            );
                          } catch (e) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error starting chat: $e')),
                            );
                          }
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            )
          else
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('chats')
                    .where('participants', arrayContains: currentUser!.uid)
                    .orderBy('lastMessageTime', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final chatDocs = snapshot.data?.docs ?? [];
                  if (chatDocs.isEmpty) {
                    return Center(child: Text('No chats yet'));
                  }
                  return ListView.builder(
                    itemCount: chatDocs.length,
                    itemBuilder: (context, index) {
                      final chat = chatDocs[index].data() as Map<String, dynamic>;
                      final participants = List<String>.from(chat['participants'] ?? []);
                      final otherUserId = participants.isEmpty ? '' : participants.firstWhere(
                        (id) => id != currentUser!.uid && id.isNotEmpty,
                        orElse: () => ''
                      );
                      final lastMessage = chat['lastMessage'] as String? ?? '';
                      final lastMessageTime = (chat['lastMessageTime'] as Timestamp?)?.toDate();
                      // Skip if otherUserId is empty
                      if (otherUserId.isEmpty) {
                        return const SizedBox.shrink();
                      }
                      
                      return FutureBuilder<DocumentSnapshot>(
                        future: _firestore.collection('users').doc(otherUserId).get(),
                        builder: (context, userSnapshot) {
                          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                            return const SizedBox.shrink();
                          }
                          final userData = userSnapshot.data!.data() as Map<String, dynamic>;
                          final userName = userData['displayName'] as String? ?? 'User';
                          final photoUrl = userData['photoURL'] as String?;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                              child: photoUrl == null ? Text(userName[0]) : null,
                            ),
                            title: Text(userName),
                            subtitle: Text(
                              lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: lastMessageTime != null
                                ? Text(DateFormat.jm().format(lastMessageTime))
                                : null,
                            onTap: () {
                              RouteConfig.navigateToUserChat(
                                context,
                                otherUserId,
                                userName,
                              );
                            },
                          );
                        },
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
