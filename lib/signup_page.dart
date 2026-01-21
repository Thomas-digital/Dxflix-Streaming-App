import 'dart:convert'; // For handling JSON
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http; // For internet connection
import 'main_screen.dart';
import 'login_page.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  // 1. CONTROLLERS
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool isLoading = false;

  // 2. FUNCTION TO SIGN UP
  Future<void> registerUser() async {
    // Basic Check
    if (usernameController.text.isEmpty ||
        emailController.text.isEmpty ||
        passwordController.text.isEmpty) {
      _showMessage("Please fill in all fields.");
      return;
    }

    setState(() {
      isLoading = true;
    });

    final url = Uri.parse("https://dxflix.com/user_auth.php");

    try {
      final response = await http.post(
        url,
        body: json.encode({
          "action": "signup",
          "username": usernameController.text
              .trim(), // WordPress needs a username
          "email": emailController.text.trim(),
          "password": passwordController.text.trim(),
        }),
      );

      final data = json.decode(response.body);

      if (data['status'] == 'success') {
        // SUCCESS: Account Created!
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Account created! Logging you in...")),
          );

          // Go to Main App
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainScreen()),
          );
        }
      } else {
        // ERROR: User exists or other issue
        _showMessage(data['message'] ?? "Signup failed");
      }
    } catch (e) {
      _showMessage("Network Error: Check your connection.");
    }

    setState(() {
      isLoading = false;
    });
  }

  // Helper for messages
  void _showMessage(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "Create Account",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Join DXFLIX to watch unlimited movies.",
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 40),

              // Username Field (WordPress needs this!)
              _buildTextField(
                Icons.person,
                "Username",
                controller: usernameController,
              ),
              const SizedBox(height: 20),

              // Email Field
              _buildTextField(
                Icons.email,
                "Email Address",
                controller: emailController,
              ),
              const SizedBox(height: 20),

              // Password Field
              _buildTextField(
                Icons.lock,
                "Password",
                isPassword: true,
                controller: passwordController,
              ),
              const SizedBox(height: 20),

              // Sign Up Button
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: isLoading
                      ? null
                      : registerUser, // Disable if loading
                  child: isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "Sign Up",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 30),

              // Link to Login
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Already have an account? ",
                    style: TextStyle(color: Colors.grey),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginPage(),
                        ),
                      );
                    },
                    child: const Text(
                      "Log In.",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    IconData icon,
    String hint, {
    bool isPassword = false,
    TextEditingController? controller,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.grey[900],
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        prefixIcon: Icon(icon, color: Colors.grey),
      ),
    );
  }
}
