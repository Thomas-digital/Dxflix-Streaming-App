import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'fullscreen_player.dart';
import 'user_data.dart';
import 'login_page.dart';
import 'download_manager.dart';

class VideoDetailPage extends StatefulWidget {
  final Map<String, dynamic> movie;
  const VideoDetailPage({super.key, required this.movie});

  @override
  State<VideoDetailPage> createState() => _VideoDetailPageState();
}

class _VideoDetailPageState extends State<VideoDetailPage> {
  // STATE VARIABLES
  bool _isDownloaded = false;
  bool _isDownloading = false;
  int _progress = 0;
  String? _taskId;

  String videoUrl = "";
  VideoPlayerController? _headerController;
  bool _isHeaderReady = false;

  // STREAM SUBSCRIPTION (Instead of ReceivePort)
  StreamSubscription? _progressSubscription;
  Timer? _safetyTimer;

  @override
  void initState() {
    super.initState();
    videoUrl = widget.movie['video_url'] ?? "";

    // 1. LISTEN TO MANAGER STREAM
    // We listen to the global manager instead of trying to bind the port ourselves
    _progressSubscription = DownloadManager().progressStream.listen((data) {
      String id = data['id'];
      DownloadTaskStatus status = data['status'];
      int progress = data['progress'];

      // Only update if this update belongs to OUR current task
      if (_taskId != null && _taskId == id) {
        if (mounted) {
          setState(() {
            _progress = progress;
            _isDownloading = (status == DownloadTaskStatus.running ||
                status == DownloadTaskStatus.enqueued);

            if (status == DownloadTaskStatus.complete) {
              _isDownloading = false;
              _isDownloaded = true;
              _refreshStatus();
            }
          });
        }
      }
    });

    // 2. CHECK STATUS
    _refreshStatus();
    _startSafetyTimer();

    // 3. START PLAYER
    _initHeaderPlayer();
  }

  @override
  void dispose() {
    _progressSubscription?.cancel(); // Stop listening
    _safetyTimer?.cancel();
    _headerController?.dispose();
    super.dispose();
  }

  // --- SAFETY TIMER ---
  void _startSafetyTimer() {
    _safetyTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _checkForActiveTask();
    });
  }

  void _refreshStatus() {
    _checkFileStatus();
    _checkForActiveTask();
  }

  // A. Check Completed Library
  Future<void> _checkFileStatus() async {
    bool exists = await DownloadManager().isMovieDownloaded(
      widget.movie['title'],
    );
    if (mounted) {
      setState(() {
        _isDownloaded = exists;
      });
    }
  }

  // B. Check Active Task
  Future<void> _checkForActiveTask() async {
    final tasks = await FlutterDownloader.loadTasks();
    if (tasks != null) {
      for (var task in tasks) {
        if (task.url == videoUrl &&
            task.status != DownloadTaskStatus.failed &&
            task.status != DownloadTaskStatus.canceled) {
          if (mounted) {
            setState(() {
              _taskId = task.taskId;
              if (task.status == DownloadTaskStatus.complete) {
                _isDownloaded = true;
                _isDownloading = false;
                _progress = 100;
              } else {
                _isDownloading = true;
                _progress = task.progress;
              }
            });
          }
          break;
        }
      }
    }
  }

  // --- HEADER PLAYER ---
  Future<void> _initHeaderPlayer() async {
    if (videoUrl.isEmpty) return;
    try {
      _headerController = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
      await _headerController!.initialize();
      _headerController!.setVolume(0);
      _headerController!.setLooping(true);
      _headerController!.play();
      if (mounted) setState(() => _isHeaderReady = true);
    } catch (e) {
      debugPrint("Header error: $e");
    }
  }

  // --- ACTIONS ---
  void _handleDownloadPress() {
    if (_isDownloaded) {
      _playLocalFile();
      return;
    }

    if (_isDownloading) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Download in progress...")),
      );
      return;
    }

    _checkLoginAndProceed(() {
      final movieData = Map<String, dynamic>.from(widget.movie);
      movieData['video_url'] = videoUrl;

      // Start download via Manager
      DownloadManager().startDownload(movieData, (message) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        // Force update immediately
        Future.delayed(const Duration(milliseconds: 500), _checkForActiveTask);
      });
    });
  }

  Future<void> _playLocalFile() async {
    final directory = await getApplicationDocumentsDirectory();
    final safeTitle = (widget.movie['title'] ?? "Movie")
        .replaceAll(RegExp(r'[^\w\s]+'), '')
        .replaceAll(" ", "_");
    final filePath = "${directory.path}/$safeTitle.mp4";

    bool fileExists = await File(filePath).exists();
    if (!mounted) return;

    if (fileExists) {
      _headerController?.pause();
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FullScreenPlayer(videoFile: File(filePath)),
        ),
      ).then((_) {
        if (mounted) _headerController?.play();
      });
    } else {
      setState(() => _isDownloaded = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("File not found. Please download again.")),
      );
    }
  }

  void _playStream() {
    _headerController?.pause();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenPlayer(videoUrl: videoUrl),
      ),
    ).then((_) {
      if (mounted) _headerController?.play();
    });
  }

  Future<void> _checkLoginAndProceed(VoidCallback onSuccess) async {
    final userData = await UserData.getUser();
    if (!mounted) return;

    bool isGuest = userData['name'] == "Guest" || userData['name'] == null;

    if (isGuest) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text("Sign In Required", style: TextStyle(color: Colors.white)),
          content: const Text("You must be signed in.", style: TextStyle(color: Colors.grey)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              },
              child: const Text("Sign In"),
            ),
          ],
        ),
      );
    } else {
      onSuccess();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- HEADER ---
            Stack(
              alignment: Alignment.bottomLeft,
              children: [
                SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: _isHeaderReady
                      ? VideoPlayer(_headerController!)
                      : Image.network(
                          widget.movie['image'] ?? "",
                          fit: BoxFit.cover,
                          color: Colors.black.withValues(alpha: 0.6),
                          colorBlendMode: BlendMode.darken,
                        ),
                ),
                Positioned(
                  top: 40,
                  left: 10,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),

            // --- INFO SECTION ---
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.movie['title'] ?? "No Title",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // PLAY BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text(
                        "Play Movie",
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      onPressed: () => _checkLoginAndProceed(_playStream),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // DOWNLOAD BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isDownloaded ? Colors.green[700] : Colors.grey[900],
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey[800],
                      ),
                      icon: _isDownloading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                value: _progress > 0 ? _progress / 100 : null,
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Icon(
                              _isDownloaded ? Icons.check_circle : Icons.download,
                            ),
                      label: Text(
                        _isDownloaded
                            ? "Watch Offline"
                            : _isDownloading
                                ? "Downloading $_progress%"
                                : "Download",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      onPressed: _isDownloading ? null : _handleDownloadPress,
                    ),
                  ),

                  const SizedBox(height: 30),
                  const Text(
                    "Synopsis",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.movie['description'] ?? "No description available.",
                    style: const TextStyle(color: Colors.white70, fontSize: 15, height: 1.5),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}