import 'dart:async'; // Required for Timer
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/services.dart';

class FullScreenPlayer extends StatefulWidget {
  final String? videoUrl;
  final File? videoFile;

  const FullScreenPlayer({super.key, this.videoUrl, this.videoFile});

  @override
  State<FullScreenPlayer> createState() => _FullScreenPlayerState();
}

class _FullScreenPlayerState extends State<FullScreenPlayer> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  
  // Status Flags
  bool _isError = false;
  bool _showUnstableWarning = false;
  bool _showTimeoutError = false;
  
  // Timer
  Timer? _networkTimer;

  @override
  void initState() {
    super.initState();
    _startNetworkTimer(); // Start counting when page opens
    _initializePlayer();
  }

  // --- TIMER LOGIC (20s / 50s) ---
  void _startNetworkTimer() {
    _networkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      
      // If video is initialized, stop tracking
      if (_videoController != null && _videoController!.value.isInitialized) {
        timer.cancel();
        setState(() {
          _showUnstableWarning = false;
          _showTimeoutError = false;
        });
        return;
      }

      // Check time passed
      if (timer.tick == 20) {
        // Show Yellow Warning
        setState(() => _showUnstableWarning = true);
      } else if (timer.tick == 50) {
        // Show Red Timeout & Stop trying
        timer.cancel();
        setState(() {
          _showTimeoutError = true;
          _showUnstableWarning = false;
        });
      }
    });
  }

  Future<void> _initializePlayer() async {
    try {
      if (widget.videoFile != null) {
        _videoController = VideoPlayerController.file(widget.videoFile!);
      } else if (widget.videoUrl != null && widget.videoUrl!.isNotEmpty) {
        _videoController = VideoPlayerController.networkUrl(
          Uri.parse(widget.videoUrl!),
        );
      } else {
        throw Exception("No valid video source");
      }

      await _videoController!.initialize();

      // SAFETY FIX: Chewie crashes if AspectRatio is 0. We default to 16:9 if unknown.
      double aspectRatio = _videoController!.value.aspectRatio;
      if (aspectRatio <= 0 || aspectRatio.isNaN) {
        aspectRatio = 16 / 9;
      }

      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
        aspectRatio: aspectRatio, // USE SAFE RATIO
        allowFullScreen: true,
        allowMuting: true,
        errorBuilder: (context, errorMessage) => Center(
          child: Text(
            errorMessage,
            style: const TextStyle(color: Colors.white),
          ),
        ),
        deviceOrientationsAfterFullScreen: [DeviceOrientation.portraitUp],
        deviceOrientationsOnEnterFullScreen: [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
      );

      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("Error: $e");
      // Only show error if we haven't already timed out
      if (!_showTimeoutError && mounted) {
        setState(() => _isError = true);
      }
    }
  }

  @override
  void dispose() {
    _networkTimer?.cancel();
    _videoController?.dispose();
    _chewieController?.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // LAYER 1: The Player or Error Screen
            if (_isError)
              _buildErrorScreen("Video Failed to Load")
            else if (_showTimeoutError)
              _buildErrorScreen(
                "Connection Timed Out.\nPlease check your internet.",
              )
            else if (_chewieController != null &&
                _chewieController!.videoPlayerController.value.isInitialized)
              Chewie(controller: _chewieController!)
            else
              // Loading Spinner
              const Center(child: CircularProgressIndicator(color: Colors.red)),

            // LAYER 2: The "Unstable" Warning Overlay (Shows on top of spinner)
            if (_showUnstableWarning && !_showTimeoutError && !_isError)
              Positioned(
                top: 50,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.yellow[800],
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.wifi_off, color: Colors.white),
                      SizedBox(width: 10),
                      Text(
                        "Network Unstable...",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 50),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[800]),
            onPressed: () => Navigator.pop(context),
            child: const Text("Go Back", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}