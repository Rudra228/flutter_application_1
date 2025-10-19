import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/theme_config.dart';
import 'dart:math' show min;

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => SearchScreenState();
}

class SearchScreenState extends State<SearchScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> users = [];
  List<String> following = [];
  String? currentUserId;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    currentUserId = _auth.currentUser?.uid;
    if (currentUserId != null) {
      loadUsers();
      loadFollowing();
    }
  }

  Future<void> loadUsers() async {
    setState(() => isLoading = true);
    
    try {
      print('Current user ID: $currentUserId');
    
      
      // Get all users from the collection
      final QuerySnapshot querySnapshot = await _firestore
          .collection('users')
          .get();

      print('Firestore Query Result:');
      print('Total documents found: ${querySnapshot.docs.length}');
      print('Documents:');
      for (var doc in querySnapshot.docs) {
        print('Doc ID: ${doc.id}');
        print('Data: ${doc.data()}');
      }

      if (!mounted) return;
      
      final filteredDocs = querySnapshot.docs
          .where((doc) => doc.id != currentUserId)
          .toList();
          
      print('Filtered docs (excluding current user): ${filteredDocs.length}');
      
      setState(() {
        users = filteredDocs.map((doc) {
          final data = doc.data() as Map<String, dynamic>;
          
          // Try to get user info from the document
          final displayName = data['displayName'] as String?;
          final email = data['email'] as String?;
          
          String name;
          if (displayName != null && displayName.isNotEmpty) {
            name = displayName;
          } else if (email != null && email.isNotEmpty) {
            name = email.split('@')[0];
          } else {
            name = 'User ${doc.id.substring(0, min(4, doc.id.length))}';
          }
          
          print('Processed user - ID: ${doc.id}, Name: $name, Email: $email');
          
          return {
            "id": doc.id,
            "name": name,
            "email": email,
            "photoURL": data['photoURL'],
          };
        }).toList();
        
        isLoading = false;
      });
      
      print('Users loaded successfully:');
      print('Total users: ${users.length}');
      for (var user in users) {
        print('- ${user["name"]} (${user["id"]})');
      }
      
    } catch (e, stackTrace) {
      print('Error loading users:');
      print('Error: $e');
      print('Stack trace: $stackTrace');
      
      if (mounted) {
        setState(() {
          isLoading = false;
          users = []; // Reset users list on error
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading users: ${e.toString()}'),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => loadUsers(),
            ),
          ),
        );
      }
    }
  }

  Future<void> loadFollowing() async {
    try {
      final docSnapshot = await _firestore
          .collection('users')
          .doc(currentUserId)
          .get();

      if (docSnapshot.exists) {
        final data = docSnapshot.data() as Map<String, dynamic>;
        setState(() {
          following = List<String>.from(data['following'] ?? []);
        });
      }
    } catch (e) {
      print('Error loading following list: $e');
    }
  }

  Future<void> toggleFollow(String userId) async {
    if (currentUserId == null) return;

    try {
      final userRef = _firestore.collection('users').doc(currentUserId);
      
      if (following.contains(userId)) {
        // Unfollow
        await userRef.update({
          'following': FieldValue.arrayRemove([userId]),
        });
        setState(() => following.remove(userId));
      } else {
        // Follow
        await userRef.update({
          'following': FieldValue.arrayUnion([userId]),
        });
        setState(() => following.add(userId));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating follow status: $e')),
      );
    }
  }

  Future<void> showFollowingDialog() async {
    final followedUsers = users.where((u) => following.contains(u["id"])).toList();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Following"),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: followedUsers.map((user) => ListTile(
              title: Text(user["name"] as String),
            )).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close"),
          ),
        ],
      ),
    );
  }

  String searchQuery = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (currentUserId == null) {
      return const Scaffold(
        body: Center(child: Text("Please log in to search users")),
      );
    }

    List<Map<String, dynamic>> filteredUsers = users
      .where((Map<String, dynamic> user) =>
        (user["name"] as String)
          .toLowerCase()
          .contains(searchQuery.toLowerCase()))
      .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Search Users"),
        actions: [
          IconButton(
            icon: const Icon(Icons.people_alt),
            tooltip: "Show Following",
            onPressed: showFollowingDialog,
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: "Search by name...",
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (String value) {
                setState(() {
                  searchQuery = value;
                });
              },
            ),
          ),
          if (isLoading)
            const Center(child: CircularProgressIndicator())
          else
            Expanded(
              child: ListView.builder(
              itemCount: filteredUsers.length,
              itemBuilder: (BuildContext context, int index) {
                final Map<String, dynamic> user = filteredUsers[index];
                final userId = user["id"] as String;
                final isFollowing = following.contains(userId);
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primaryLight,
                        child: Text(
                          ((user["name"] as String?)?.isNotEmpty == true) 
                              ? (user["name"] as String)[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        user["name"] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      trailing: ElevatedButton(
                        onPressed: () => toggleFollow(userId),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isFollowing
                              ? AppColors.primaryDark
                              : AppColors.accent,
                          side: isFollowing
                              ? BorderSide(color: AppColors.accent)
                              : BorderSide.none,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        child: Text(
                          isFollowing ? "UNFOLLOW" : "FOLLOW",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      onTap: () async {
                        // Only allow live location sharing if both users follow each other
                        bool isMutual = false;
                        try {
                          // Get the other user's following list
                          final otherUserDoc = await _firestore.collection('users').doc(userId).get();
                          if (otherUserDoc.exists) {
                            final otherData = otherUserDoc.data() as Map<String, dynamic>;
                            final otherFollowing = List<String>.from(otherData['following'] ?? []);
                            isMutual = isFollowing && otherFollowing.contains(currentUserId);
                          }
                        } catch (e) {
                          isMutual = false;
                        }
                        if (isMutual) {
                          // TODO: Show live location sharing UI
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Live location sharing enabled!")),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text("Both users must follow each other to share location.")),
                          );
                        }
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}