import 'package:flutter/material.dart';
import 'package:roomloom/screens/home/home_screen.dart';
import 'package:roomloom/screens/new_furniture_screen.dart';
import 'package:roomloom/screens/old_furniture_screen.dart';
import 'package:roomloom/screens/ai_room_screen.dart';

class AppLayout extends StatefulWidget {
  const AppLayout({super.key});

  @override
  State<AppLayout> createState() => _AppLayoutState();
}

class _AppLayoutState extends State<AppLayout> {
  int _currentIndex = 0;

  void _onTap(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  // Widget build(BuildContext context) {
  Widget build(BuildContext context) {
    Widget currentPage;
    switch (_currentIndex) {
      case 0:
        currentPage = HomeScreen(key: PageStorageKey('HomeScreen'));
        break;
      case 1:
        currentPage = NewFurnitureScreen(
          key: PageStorageKey('NewFurnitureScreen'),
        );
        break;
      case 2:
        currentPage = OldFurnitureScreen(
          key: PageStorageKey('OldFurnitureScreen'),
        );
        break;
      case 3:
        currentPage = AiRoomDesignScreen(key: PageStorageKey('AiRoomScreen'));
        break;
      default:
        currentPage = HomeScreen(key: PageStorageKey('HomeScreen'));
    }
    return Scaffold(
      body: currentPage,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFEFE7DC),
          border: Border(
            top: BorderSide(color: Colors.brown.shade100, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: const Color(0xFFEFE7DC),
          selectedItemColor: const Color(0xFF5D4037),
          unselectedItemColor: Colors.grey,
          items: [
            _buildNavItem(Icons.home_outlined, "Home", 0),
            _buildNavItem(Icons.add_circle_outline, "New Furniture", 1),
            _buildNavItem(Icons.chair_alt_outlined, "Old Furniture", 2),
            _buildNavItem(Icons.auto_awesome_outlined, "AI Room", 3),
          ],
        ),
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem(
    IconData icon,
    String label,
    int index,
  ) {
    final bool isSelected = _currentIndex == index;
    return BottomNavigationBarItem(
      icon: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSelected)
            Container(
              height: 4,
              width: 60,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF5D4037),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          Icon(icon),
        ],
      ),
      label: label,
    );
  }
}
