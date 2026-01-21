import 'package:flutter/material.dart';
import 'home_page.dart';        // Your Movie Home Page
import 'audiobooks_page.dart';  // New Audio Page
import 'profile_page.dart';     // New Profile Page

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0; // 0 = Home, 1 = Audio, 2 = Profile

  // List of pages to switch between
  final List<Widget> _pages = [
    const HomePage(),       // The Netflix-style page you built
    const AudiobooksPage(), // The new Audio list
    const ProfilePage(),    // The User Settings
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex], // Shows the page based on the index
      
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.black, // Dark bar
        selectedItemColor: Colors.red, // Active icon is Red
        unselectedItemColor: Colors.grey, // Inactive is Grey
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index; // Switches the page
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.headphones), label: "Audiobooks"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}