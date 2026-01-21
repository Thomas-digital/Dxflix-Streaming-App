import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'main_screen.dart'; // Make sure this matches your actual Home/Main file name

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();

    // 1. Point to the video file
    _controller = VideoPlayerController.asset('assets/videos/intro.mp4')
      ..initialize().then((_) {
        // 2. Refresh to show the first frame
        setState(() {
          _isInitialized = true;
        });

        // 3. Play the video
        _controller.setVolume(0.0);
        _controller.play();
      });

    // 4. Listen for when the video ends
    _controller.addListener(() {
      if (_controller.value.position >= _controller.value.duration) {
        _navigateToHome();
      }
    });
  }

  void _navigateToHome() {
    // Stop the listener so it doesn't trigger twice
    _controller.removeListener(() {});

    // Go to the Main Screen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const MainScreen()),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Background color matches video
      body: Center(
        child: _isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const SizedBox(), // Show nothing while loading (briefly)
      ),
    );
  }
}
