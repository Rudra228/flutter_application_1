import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import '../config/route_config.dart';
import 'room_list_page.dart';
import 'search_page.dart';
import 'maps_page.dart';
   // IT CONTAINS THE DASHBOARD PAGE WHICH IS THE MAIN PAGE AFTER LOGIN
   // IT CONTAINS THE CHAT PAGE, MAP PAGE AND SEARCH PAGE
   //LATER IT WILL CONTAIN THE PROFILE PAGE
   // AND AT THE VERY FIRST IT WILL PROFILE PAGE 
    
  
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0;
  bool _showWelcome = true;
  Timer? _welcomeTimer;

  final List<Widget> _pages = [
    const _HomeTab(),
    const RoomListPage(),
    const _MapPage(),
    const SearchScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final display = user?.displayName ?? user?.email ?? 'User';

    return Scaffold(
      appBar: _showWelcome
          ? AppBar(
              title: const Text('K Connect'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    await FirebaseAuth.instance.signOut();
                    if (!context.mounted) return;
                    RouteConfig.navigateToLogin(context);
                  },
                ),
              ],
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Animated welcome message that fades out after a short delay
                AnimatedOpacity(
                  opacity: _showWelcome ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 500),
                  child: Text('Welcome, $display', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _currentIndex,
              children: _pages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
  backgroundColor: Colors.purple.shade700,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        selectedIconTheme: const IconThemeData(color: Colors.white),
        unselectedIconTheme: const IconThemeData(color: Colors.white70),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: 'Chats'),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Map'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _welcomeTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      setState(() {
        _showWelcome = false;
      });
    });
  }

  @override
  void dispose() {
    _welcomeTimer?.cancel();
    super.dispose();
  }
}

class _MapPage extends StatelessWidget {
  const _MapPage();

  @override
  Widget build(BuildContext context) {
    // Use the real MapScreen implementation (OpenStreetMap via flutter_map)
    return const MapScreen();
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final display = user?.displayName ?? user?.email ?? 'User';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Hello, $display', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => RouteConfig.navigateToSearch(context),
            child: const Text('Go to Search'),
          ),
        ],
      ),
    );
  }
}

