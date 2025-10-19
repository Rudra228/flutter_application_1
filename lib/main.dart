import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'config/theme_config.dart';
import 'config/route_config.dart';
import 'package:firebase_core/firebase_core.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load .env file
  await dotenv.load(fileName: ".env");
  
  try {
    await Firebase.initializeApp();
    print('Firebase initialized successfully');
  } catch (e) {
    print('Firebase initialization failed: '
        'Error: '
        '[31m$e[0m');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'K Connect',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
  onGenerateRoute: RouteConfig.generateRoute,
  initialRoute: RouteNames.login,
    );
  }
}
