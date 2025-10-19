library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Default connector for Firebase services
/// Manages connection configuration and instance creation
class DefaultConnector {
  /// Firebase project configuration
  static const String projectId = 'kconnect';
  static const String region = 'us-central1';

  /// Private constructor for singleton pattern
  DefaultConnector._();

  /// Singleton instance
  static final DefaultConnector instance = DefaultConnector._();

  /// Get Firestore instance
  FirebaseFirestore get firestore => FirebaseFirestore.instance;

  /// Get Auth instance
  FirebaseAuth get auth => FirebaseAuth.instance;

  /// Current user
  User? get currentUser => auth.currentUser;

  /// Check if user is signed in
  bool get isSignedIn => currentUser != null;
}