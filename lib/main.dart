import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart'; // Required for downloads
import 'splash_screen.dart'; // Ensures your splash screen loads

void main() async {
  // 1. CRITICAL: Initialize the Flutter engine bindings first
  WidgetsFlutterBinding.ensureInitialized();

  // 2. CRITICAL: Initialize the downloader plugin
  // If you skip this, downloads will be stuck at 1% forever.
  await FlutterDownloader.initialize(
    debug: true, // Set to 'false' only when you upload to the store
    ignoreSsl: true // Helps avoid errors with some video links
  );

  // 3. Run the app
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // Hides the "Debug" banner
      title: 'DxFlix',
      
      // Theme Configuration
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
        // Optional: Make the background black by default for a movie app feel
        scaffoldBackgroundColor: Colors.black, 
      ),
      
      // Start with the Splash Screen
      home: const SplashScreen(),
    );
  }
}