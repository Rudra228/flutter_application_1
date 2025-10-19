import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<void> createUserInFirestore(User user) async {
  final userDoc = FirebaseFirestore.instance.collection('users').doc(user.uid);
  await userDoc.set({
    'displayName': user.displayName ?? 'User',
    'displayName_lower': (user.displayName ?? 'User').toLowerCase(),
    'email': user.email ?? '',
    'photoURL': user.photoURL,
    'uid': user.uid,
    'following': <String>[],
    'createdAt': FieldValue.serverTimestamp(),
    'lastSeen': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
}