import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../pages/home_page.dart';
import '../pages/dashboard_page.dart';
import '../pages/sign_up.dart';
import '../pages/search_page.dart';
import '../pages/room_list_page.dart';
import '../pages/chat_page.dart';

/// Route names used throughout the app
class RouteNames {
  static const String home = '/';
  static const String signup = '/signup';
  static const String login = '/login';
  static const String profile = '/profile';
  static const String search = '/search';
  static const String chat = '/chat';
  static const String rooms = '/rooms';
}

/// Route configuration for the app
class RouteConfig {
  /// Get the route generator function for MaterialApp
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.home:
        return MaterialPageRoute(
          builder: (_) => const DashboardPage(),
          settings: settings,
        );
      case RouteNames.login:
        return MaterialPageRoute(
          builder: (_) => const HomePage(),
          settings: settings,
        );
      case RouteNames.signup:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => SignUpData(),
            child: const SignUpScreen(),
          ),
          settings: settings,
        );
      case RouteNames.search:
        return MaterialPageRoute(
          builder: (_) => const SearchScreen(),
          settings: settings,
        );
      case RouteNames.rooms:
        return MaterialPageRoute(
          builder: (_) => const RoomListPage(),
          settings: settings,
        );
        
      case RouteNames.chat:
        // Validate chat arguments
        final args = settings.arguments;
        if (args is Map<String, dynamic> &&
            args['userId'] is String &&
            args['userName'] is String) {
          return MaterialPageRoute(
            builder: (_) => ChatPage(
              userId: args['userId'] as String,
              userName: args['userName'] as String,
            ),
            settings: settings,
          );
        }
        // Fallback to room list if no valid args
        return MaterialPageRoute(
          builder: (_) => const RoomListPage(),
          settings: settings,
        );
      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }

  /// Navigation methods
  /// Navigate to home screen and clear navigation stack
  static Future<void> navigateToHome(BuildContext context) async {
    if (context.mounted) {
      await Navigator.pushNamedAndRemoveUntil(
        context,
        RouteNames.home,
        (route) => false, // Removes all previous routes
      );
    }
  }

  /// Navigate to signup screen
  static Future<void> navigateToSignup(BuildContext context) async {
    if (context.mounted) {
      await Navigator.pushNamed(context, RouteNames.signup);
    }
  }

  /// Navigate to login screen
  static Future<void> navigateToLogin(BuildContext context) async {
    if (context.mounted) {
      await Navigator.pushNamed(context, RouteNames.login);
    }
  }

  /// Navigate to profile screen
  static Future<void> navigateToProfile(BuildContext context) async {
    if (context.mounted) {
      await Navigator.pushNamed(context, RouteNames.profile);
    }
  }

  /// Navigate to search screen
  static Future<void> navigateToSearch(BuildContext context) async {
    if (context.mounted) {
      await Navigator.pushNamed(context, RouteNames.search);
    }
  }

  /// Navigate to a user's 1:1 chat
  static Future<void> navigateToUserChat(BuildContext context, String userId, String userName) async {
    if (context.mounted) {
      await Navigator.pushNamed(
        context,
        RouteNames.chat,
        arguments: <String, String>{
          'userId': userId,
          'userName': userName,
        },
      );
    }
  }
}