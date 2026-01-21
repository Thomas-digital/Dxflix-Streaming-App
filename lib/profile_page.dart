import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart'; // Add this to pubspec.yaml if missing
import 'user_data.dart'; 
import 'plans_page.dart';
import 'downloads_page.dart';
import 'login_page.dart';
import 'notifications_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isGuest = true;
  String _name = "Guest User";
  String _email = "Sign in to sync data";

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final userData = await UserData.getUser();
    if (userData['name'] == "Guest" || userData['name'] == null) {
      if (mounted) {
        setState(() {
          _isGuest = true;
          _name = "Guest User";
          _email = "Sign in to sync data";
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isGuest = false;
          _name = userData['name']!;
          _email = userData['email']!;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    await UserData.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  // --- Email Support Function ---
  Future<void> _contactSupport() async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: 'support@dxflix.com', // Replace with your support email
      query: 'subject=DXFLIX Support Request',
    );
    
    try {
      if (!await launchUrl(emailLaunchUri)) {
        debugPrint("Could not launch email client");
      }
    } catch (e) {
      debugPrint("Error launching email: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 20),

              // --- AVATAR ---
              CircleAvatar(
                radius: 50,
                backgroundColor: _isGuest ? Colors.grey[800] : Colors.red,
                child: Icon(
                  Icons.person,
                  size: 50,
                  color: _isGuest ? Colors.white54 : Colors.white,
                ),
              ),
              const SizedBox(height: 10),

              // NAME
              Text(
                _name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              // EMAIL
              Text(
                _email,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),

              const SizedBox(height: 30),

              // --- MENU ITEMS ---
              
              // 1. SUBSCRIPTION
              _buildSettingItem(
                Icons.card_membership,
                "Manage Subscription",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const PlansPage()),
                  );
                },
              ),

              // 2. DOWNLOADS (Real Secure Storage)
              _buildSettingItem(
                Icons.download,
                "Downloads",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const DownloadsPage(),
                    ),
                  );
                },
              ),

              // 3. NOTIFICATIONS (Real Database Connection)
              _buildSettingItem(
                Icons.notifications,
                "Announcements",
                onTap: () {
                    Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const NotificationsPage(),
                    ),
                  );
                },
              ),

              // 4. SUPPORT (Real Email Launch)
              _buildSettingItem(
                Icons.headset_mic, 
                "Contact Support", 
                onTap: _contactSupport
              ),

              const SizedBox(height: 20),
              const Divider(color: Colors.grey),
              const SizedBox(height: 20),

              // --- LOGOUT / SIGN IN ---
              if (_isGuest)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red, 
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                          Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const LoginPage()),
                        );
                      },
                      child: const Text(
                        "Sign In / Register",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                )
              else
                _buildSettingItem(
                  Icons.logout,
                  "Log Out",
                  isRed: true,
                  onTap: _handleLogout,
                ),

              const SizedBox(height: 40),
              
              // Version Number
              const Text(
                "v1.0.0",
                style: TextStyle(color: Colors.white24),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingItem(
    IconData icon,
    String title, {
    bool isRed = false,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: isRed ? Colors.red : Colors.white),
      title: Text(
        title,
        style: TextStyle(
          color: isRed ? Colors.red : Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        color: Colors.grey,
        size: 16,
      ),
      onTap: onTap,
    );
  }
}