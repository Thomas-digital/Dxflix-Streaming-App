import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'download_manager.dart';
import 'fullscreen_player.dart';

class DownloadsPage extends StatefulWidget {
  const DownloadsPage({super.key});

  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState extends State<DownloadsPage> {
  // Active tasks and library items
  List<DownloadTask> _activeTasks = [];
  List<Map<String, dynamic>> _library = [];
  bool _isLoading = true;

  // FAST CACHE for instant UI updates
  final Map<String, int> _progressMap = {};
  final Map<String, DownloadTaskStatus> _statusMap = {};

  // STREAM SUBSCRIPTION
  StreamSubscription? _progressSubscription;
  Timer? _safetyTimer;

  @override
  void initState() {
    super.initState();

    // 1. LISTEN TO THE MANAGER'S STREAM
    _progressSubscription = DownloadManager().progressStream.listen((data) {
      String id = data['id'];
      DownloadTaskStatus status = data['status'];
      int progress = data['progress'];

      if (mounted) {
        setState(() {
          _progressMap[id] = progress;
          _statusMap[id] = status;

          // If a download finishes, refresh to move it to "Library"
          if (status == DownloadTaskStatus.complete) {
            _loadTasks();
            _refreshLibrary();
          }
        });
      }
    });

    // 2. Initial Load
    _loadTasks();
    _refreshLibrary();

    // 3. Safety Timer (Ensures UI never gets stuck)
    _startSafetyTimer();
  }

  @override
  void dispose() {
    _progressSubscription?.cancel();
    _safetyTimer?.cancel();
    super.dispose();
  }

  void _startSafetyTimer() {
    _safetyTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _loadTasks();
    });
  }

  // --- DATA LOADING ---
  Future<void> _loadTasks() async {
    final tasks = await FlutterDownloader.loadTasks();
    if (mounted) {
      setState(() {
        // Active tasks are NOT complete and NOT canceled
        _activeTasks = tasks
                ?.where((t) =>
                    t.status != DownloadTaskStatus.complete &&
                    t.status != DownloadTaskStatus.canceled)
                .toList() ??
            [];

        // Update cache
        for (var t in _activeTasks) {
          if (!_progressMap.containsKey(t.taskId)) {
            _progressMap[t.taskId] = t.progress;
            _statusMap[t.taskId] = t.status;
          }
        }
      });
    }
  }

  Future<void> _refreshLibrary() async {
    final data = await DownloadManager().getCompletedDownloads();
    if (mounted) {
      setState(() {
        _library = data;
        _isLoading = false;
      });
    }
  }

  void _playLocalVideo(String filePath) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenPlayer(videoFile: File(filePath)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Downloads", style: TextStyle(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadTasks();
              _refreshLibrary();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. ACTIVE DOWNLOADS SECTION
            if (_activeTasks.isNotEmpty) ...[
              const Text(
                "Downloading...",
                style: TextStyle(
                  color: Colors.orange,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              ..._activeTasks.map((task) => _buildSystemTaskCard(task)),
              const Divider(color: Colors.grey, height: 40),
            ],

            // 2. LIBRARY SECTION
            const Text(
              "Library",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 10),

            // 3. LOGIC TO HANDLE LOADING AND EMPTY STATES
            _isLoading
                ? const Padding(
                    padding: EdgeInsets.only(top: 50),
                    child: Center(
                        child: CircularProgressIndicator(color: Colors.red)),
                  )
                : (_library.isEmpty && _activeTasks.isEmpty)
                    ? _buildEmptyState()
                    : ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _library.length,
                        itemBuilder: (context, index) {
                          return _buildCompletedCard(_library[index]);
                        },
                      ),
          ],
        ),
      ),
    );
  }

  Widget _buildSystemTaskCard(DownloadTask task) {
    final liveProgress = _progressMap[task.taskId] ?? task.progress;
    final liveStatus = _statusMap[task.taskId] ?? task.status;

    bool isPaused = liveStatus == DownloadTaskStatus.paused;
    bool isFailed = liveStatus == DownloadTaskStatus.failed;
    int safeProgress = liveProgress.clamp(0, 100);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          // FIX: Replaced .withOpacity() with .withValues(alpha:)
          color: isFailed ? Colors.red : Colors.orange.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                isPaused
                    ? Icons.pause_circle
                    : (isFailed ? Icons.error : Icons.downloading),
                color: isFailed ? Colors.red : Colors.orange,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  task.filename ?? "Unknown",
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // CONTROLS
              if (liveStatus == DownloadTaskStatus.running)
                IconButton(
                  icon: const Icon(Icons.pause, color: Colors.white),
                  onPressed: () =>
                      DownloadManager().pauseDownload(task.taskId),
                ),
              if (isPaused || isFailed)
                IconButton(
                  icon: const Icon(Icons.play_arrow, color: Colors.white),
                  onPressed: () {
                    if (isFailed) {
                      DownloadManager().retryDownload(task.taskId);
                    } else {
                      DownloadManager().resumeDownload(task.taskId);
                    }
                  },
                ),
              // CANCEL
              IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () async {
                  await FlutterDownloader.remove(
                    taskId: task.taskId,
                    shouldDeleteContent: true,
                  );
                  _loadTasks();
                },
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: LinearProgressIndicator(
                  value: safeProgress / 100.0,
                  backgroundColor: Colors.grey[800],
                  color: isFailed ? Colors.red : Colors.orange,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                "$safeProgress%",
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedCard(Map<String, dynamic> movie) {
    double sizeVal = (movie['fileSize'] is int)
        ? (movie['fileSize'] as int).toDouble()
        : (movie['fileSize'] ?? 0.0);
    final sizeMb = (sizeVal / (1024 * 1024)).toStringAsFixed(1);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            movie['image'] ?? "",
            width: 60,
            height: 90,
            fit: BoxFit.cover,
            errorBuilder: (c, e, s) => Container(
              width: 60,
              height: 90,
              color: Colors.grey[800],
              child: const Icon(Icons.movie, color: Colors.white),
            ),
          ),
        ),
        title: Text(
          movie['title'],
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          maxLines: 1,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  // FIX: Replaced .withOpacity() with .withValues(alpha:)
                  color: Colors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  "READY",
                  style: TextStyle(
                      color: Colors.green,
                      fontSize: 10,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Text("$sizeMb MB",
                  style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ),
        onTap: () => _playLocalVideo(movie['filePath']),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.red),
          onPressed: () async {
            await DownloadManager().deleteMovie(
              movie['jsonPath'],
              movie['filePath'],
            );
            _refreshLibrary();
          },
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.only(top: 40),
      child: Center(
        child: Text("Library Empty", style: TextStyle(color: Colors.grey)),
      ),
    );
  }
}