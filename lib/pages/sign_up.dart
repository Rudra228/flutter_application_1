import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../config/route_config.dart';

/// Data model for the sign-up form.
/// Manages user input, loading state, and error messages.
class SignUpData extends ChangeNotifier {
  String _username = '';
  String _email = '';
  String _password = '';
  String _confirmPassword = '';
  bool _isLoading = false;
  String? _errorMessage;

  String get username => _username;
  String get email => _email;
  String get password => _password;
  String get confirmPassword => _confirmPassword;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void setUsername(String value) {
    _username = value;
    notifyListeners();
  }

  void setEmail(String value) {
    _email = value;
    notifyListeners();
  }

  void setPassword(String value) {
    _password = value;
    notifyListeners();
  }

  void setConfirmPassword(String value) {
    _confirmPassword = value;
    notifyListeners();
  }

  /// Sign up using Firebase Authentication
  /// Returns true on success, false on failure.
  Future<bool> signUp() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    if (_username.isEmpty ||
        _email.isEmpty ||
        _password.isEmpty ||
        _confirmPassword.isEmpty) {
      _errorMessage = 'All fields are required.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    if (_password != _confirmPassword) {
      _errorMessage = 'Passwords do not match.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    if (_password.length < 6) {
      _errorMessage = 'Password must be at least 6 characters.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(_email)) {
      _errorMessage = 'Please enter a valid email address.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _email,
        password: _password,
      );

      // update display name on the Firebase user
      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(_username);
        // write a user document to Firestore with all required fields
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'displayName': _username,
          'displayName_lower': _username.toLowerCase(),
          'email': _email,
          'photoURL': null,
          'uid': user.uid,
          'following': <String>[],
          'createdAt': FieldValue.serverTimestamp(),
          'lastSeen': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      _errorMessage = 'Sign-up successful! Welcome, $_username.';
      _username = '';
      _email = '';
      _password = '';
      _confirmPassword = '';
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _errorMessage = 'Email is already in use.';
      } else if (e.code == 'invalid-email') {
        _errorMessage = 'Invalid email address.';
      } else if (e.code == 'weak-password') {
        _errorMessage = 'Password is too weak.';
      } else {
        _errorMessage = 'Sign-up failed: ${e.message}';
      }
    } catch (e) {
      _errorMessage = 'Sign-up failed: $e';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }
}

/// A custom text input field with consistent styling.
class _SignUpTextField extends StatelessWidget {
  const _SignUpTextField({
    required this.label,
    required this.onChanged,
    this.obscureText = false,
    this.keyboardType,
    this.initialValue,
  });

  final String label;
  final ValueChanged<String> onChanged;
  final bool obscureText;
  final TextInputType? keyboardType;
  final String? initialValue;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: initialValue,
      onChanged: onChanged,
      obscureText: obscureText,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black87),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 16.0,
          horizontal: 20.0,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: BorderSide.none, // No visible border normally
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: Colors.grey, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: const BorderSide(color: Colors.deepOrangeAccent, width: 2.0),
        ),
      ),
      cursorColor: Colors.deepOrangeAccent,
    );
  }
}

/// The main sign-up screen widget.
class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Overall background
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
          child: Consumer<SignUpData>(
            builder: (BuildContext context, SignUpData signUpData, Widget? child) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'Create Account',
                    style: TextStyle(
                      fontSize: 34.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepOrange.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12.0),
                  Text(
                    'Join our community to unlock amazing features!',
                    style: TextStyle(
                      fontSize: 16.0,
                      color: Colors.grey.shade700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40.0),
                  _SignUpTextField(
                    label: 'Username',
                    initialValue: signUpData.username,
                    onChanged: signUpData.setUsername,
                  ),
                  const SizedBox(height: 20.0),
                  _SignUpTextField(
                    label: 'Email',
                    initialValue: signUpData.email,
                    onChanged: signUpData.setEmail,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 20.0),
                  _SignUpTextField(
                    label: 'Password',
                    initialValue: signUpData.password,
                    onChanged: signUpData.setPassword,
                    obscureText: true,
                  ),
                  const SizedBox(height: 20.0),
                  _SignUpTextField(
                    label: 'Confirm Password',
                    initialValue: signUpData.confirmPassword,
                    onChanged: signUpData.setConfirmPassword,
                    obscureText: true,
                  ),
                  const SizedBox(height: 30.0),
                  if (signUpData.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 20.0),
                      child: Text(
                        signUpData.errorMessage!,
                        style: TextStyle(
                          color: signUpData.errorMessage!.contains('successful')
                              ? Colors.green.shade700
                              : Colors.red.shade700,
                          fontSize: 16.0,
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ElevatedButton(
                    onPressed: signUpData.isLoading
                        ? null
                        : () async {
                            final success = await signUpData.signUp();
                            if (success) {
                              if (!context.mounted) return;
                              RouteConfig.navigateToHome(context);
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrangeAccent,
                      padding: const EdgeInsets.symmetric(vertical: 16.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      shadowColor: Colors.deepOrangeAccent.withOpacity(0.4),
                      elevation: 8.0,
                    ),
                    child: signUpData.isLoading
                        ? const SizedBox(
                            width: 24.0,
                            height: 24.0,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : const Text(
                            'Sign Up',
                            style: TextStyle(
                              fontSize: 18.0,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                  ),
                  const SizedBox(height: 20.0),
                  TextButton(
                    onPressed: () => RouteConfig.navigateToHome(context),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.deepOrangeAccent.shade100,
                    ),
                    child: Text(
                      'Already have an account? Log In',
                      style: TextStyle(
                        color: Colors.deepOrange.shade600,
                        fontSize: 16.0,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}