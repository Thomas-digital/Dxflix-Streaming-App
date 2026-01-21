import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

class AudioDetailPage extends StatefulWidget {
  final Map<String, dynamic> book;
  const AudioDetailPage({super.key, required this.book});

  @override
  State<AudioDetailPage> createState() => _AudioDetailPageState();
}

class _AudioDetailPageState extends State<AudioDetailPage> {
  late AudioPlayer _audioPlayer;

  // Player State
  bool _isPlaying = false;
  bool _isLoading = true;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  // Network State
  bool _showUnstableWarning = false;
  Timer? _networkTimer;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
    _startNetworkTimer(); // Start monitoring
    _initAudio(); // Start loading
  }

  // --- 1. INFINITE TIMER (Notifications Only) ---
  void _startNetworkTimer() {
    _networkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      // If audio is playing or ready, we are good. Hide warning.
      if (_audioPlayer.processingState == ProcessingState.ready ||
          _position.inSeconds > 0) {
        if (_showUnstableWarning) setState(() => _showUnstableWarning = false);
        // We do NOT stop the timer; we keep watching in case buffering stalls later.
      }
      // If we are stuck loading for > 20 seconds, show warning.
      else if (_isLoading && timer.tick > 20) {
        if (!_showUnstableWarning) setState(() => _showUnstableWarning = true);
      }

      // NOTE: We removed the "50s Timeout". It will now spin forever.
    });
  }

  // --- 2. INFINITE RETRY LOGIC ---
  Future<void> _initAudio() async {
    String url = widget.book['audio_url'] ?? "";

    // Basic Validation
    if (url.isEmpty || !url.startsWith("http")) {
      // Just use fallback to prevent crash, but don't stop.
      url = "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3";
    }

    try {
      // Setup Listeners (We attach these every time we init to ensure UI updates)
      _audioPlayer.durationStream.listen((d) {
        if (mounted) setState(() => _duration = d ?? Duration.zero);
      });
      _audioPlayer.positionStream.listen((p) {
        if (mounted) setState(() => _position = p);
      });
      _audioPlayer.playerStateStream.listen((state) {
        if (mounted) {
          setState(() {
            _isPlaying = state.playing;
            // Update loading state based on buffering status
            _isLoading =
                state.processingState == ProcessingState.buffering ||
                state.processingState == ProcessingState.loading;
          });
        }
      });

      // Attempt to Load
      debugPrint("🎧 Attempting to Load: $url");
      await _audioPlayer.setUrl(url);
      _audioPlayer.play();
    } catch (e) {
      debugPrint("❌ Load Failed: $e");
      debugPrint("🔄 Retrying in 3 seconds...");

      // RETRY MECHANISM
      if (mounted) {
        setState(() {
          _isLoading = true; // Keep the spinner going
        });

        // Wait 3 seconds, then try again (Recursive)
        await Future.delayed(const Duration(seconds: 3));
        _initAudio();
      }
    }
  }

  @override
  void dispose() {
    _networkTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.keyboard_arrow_down,
            color: Colors.white,
            size: 30,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // LAYER 1: PLAYER UI (Always Visible)
            _buildPlayerUI(),

            // LAYER 2: WARNING OVERLAY (Yellow Box)
            // Only shows if loading takes > 20s
            if (_showUnstableWarning && _isLoading)
              Positioned(
                top: 10,
                left: 0,
                right: 0,
                child: Center(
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
                        Icon(Icons.wifi_off, color: Colors.white, size: 20),
                        SizedBox(width: 10),
                        Text(
                          "Poor connection... Retrying",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayerUI() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // 1. ALBUM ART
          Container(
            height: 300,
            width: 300,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.5),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
              image: DecorationImage(
                image: NetworkImage(
                  widget.book['image'] ?? "https://via.placeholder.com/300",
                ),
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 40),

          // 2. TEXT
          Text(
            widget.book['title'] ?? "Unknown Title",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
          const SizedBox(height: 10),
          Text(
            widget.book['author'] ?? "Unknown Author",
            style: const TextStyle(color: Colors.grey, fontSize: 16),
          ),
          const SizedBox(height: 40),

          // 3. SLIDER
          Slider(
            activeColor: Colors.red,
            inactiveColor: Colors.grey[800],
            min: 0,
            max: _duration.inSeconds.toDouble() > 0
                ? _duration.inSeconds.toDouble()
                : 1.0,
            value: _position.inSeconds.toDouble().clamp(
              0,
              _duration.inSeconds.toDouble(),
            ),
            onChanged: (value) =>
                _audioPlayer.seek(Duration(seconds: value.toInt())),
          ),

          // 4. TIMESTAMPS
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _formatDuration(_position),
                  style: const TextStyle(color: Colors.grey),
                ),
                Text(
                  _formatDuration(_duration),
                  style: const TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // 5. CONTROLS
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.replay_10,
                  color: Colors.white,
                  size: 30,
                ),
                onPressed: () =>
                    _audioPlayer.seek(_position - const Duration(seconds: 10)),
              ),

              // MAIN PLAY BUTTON
              Container(
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  iconSize: 40,
                  // If loading, show spinner. Else show Play/Pause
                  icon: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 3,
                          ),
                        )
                      : Icon(
                          _isPlaying ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                        ),
                  // Disable click if loading
                  onPressed: () => _isLoading
                      ? null
                      : (_isPlaying
                            ? _audioPlayer.pause()
                            : _audioPlayer.play()),
                ),
              ),

              IconButton(
                icon: const Icon(
                  Icons.forward_10,
                  color: Colors.white,
                  size: 30,
                ),
                onPressed: () =>
                    _audioPlayer.seek(_position + const Duration(seconds: 10)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
