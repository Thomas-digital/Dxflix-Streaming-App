import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_downloader/flutter_downloader.dart';

class DownloadManager {
  static final DownloadManager _instance = DownloadManager._internal();
  factory DownloadManager() => _instance;

  final StreamController<Map<String, dynamic>> _progressStream =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get progressStream => _progressStream.stream;

  final ReceivePort _port = ReceivePort();

  DownloadManager._internal() {
    _initIsolate();
  }

  void _initIsolate() {
    IsolateNameServer.registerPortWithName(
      _port.sendPort,
      'downloader_send_port',
    );

    _port.listen((dynamic data) {
      String id = data[0];
      DownloadTaskStatus status = data[1];
      int progress = data[2];

      _progressStream.add({"id": id, "status": status, "progress": progress});
    });

    try {
      // NOTE: We refer to the top-level function here
      FlutterDownloader.registerCallback(downloadCallback);
    } catch (e) {
      debugPrint("Callback already registered: $e");
    }
  }

  // --- START DOWNLOAD ---
  Future<void> startDownload(
    Map<String, dynamic> movie,
    Function(String) showSnack,
  ) async {
    final directory = await getApplicationDocumentsDirectory();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final safeTitle = (movie['title'] ?? "Movie")
        .replaceAll(RegExp(r'[^\w\s]+'), '')
        .replaceAll(" ", "_");
    final fileName = "$safeTitle.mp4";

    if (await isMovieDownloaded(movie['title'])) {
      showSnack("Movie already in Library!");
      return;
    }

    final taskId = await FlutterDownloader.enqueue(
      url: movie['video_url'],
      savedDir: directory.path,
      fileName: fileName,
      showNotification: true,
      openFileFromNotification: false,
      saveInPublicStorage: false,
    );

    if (taskId != null) {
      final jsonFile = File("${directory.path}/$fileName.json");
      await jsonFile.writeAsString(
        jsonEncode({
          "title": movie['title'],
          "image": movie['image'],
          "description": movie['description'],
          "filePath": "${directory.path}/$fileName",
          "jsonPath": jsonFile.path,
          "taskId": taskId,
          "date": DateTime.now().toIso8601String(),
        }),
      );
      showSnack("Download started... Check Notification Bar.");
    }
  }

  // --- ACTIONS ---
  Future<void> pauseDownload(String taskId) async {
    await FlutterDownloader.pause(taskId: taskId);
  }

  Future<void> resumeDownload(String taskId) async {
    await FlutterDownloader.resume(taskId: taskId);
  }

  Future<void> retryDownload(String taskId) async {
    await FlutterDownloader.retry(taskId: taskId);
  }

  // --- LIBRARY ---
  Future<List<Map<String, dynamic>>> getCompletedDownloads() async {
    final directory = await getApplicationDocumentsDirectory();
    final List<Map<String, dynamic>> downloads = [];

    if (!await directory.exists()) return [];

    final tasks = await FlutterDownloader.loadTasks() ?? [];
    final incompleteTaskIds = tasks
        .where(
          (t) =>
              t.status == DownloadTaskStatus.running ||
              t.status == DownloadTaskStatus.paused ||
              t.status == DownloadTaskStatus.enqueued,
        )
        .map((t) => t.taskId)
        .toSet();

    try {
      final List<FileSystemEntity> files = directory.listSync();
      for (var file in files) {
        if (file.path.endsWith(".json")) {
          try {
            final content = await File(file.path).readAsString();
            var data = jsonDecode(content);
            File video = File(data['filePath']);
            String? taskId = data['taskId'];

            if (await video.exists()) {
              int size = await video.length();
              if (size > 0 &&
                  (taskId == null || !incompleteTaskIds.contains(taskId))) {
                data['fileSize'] = size;
                downloads.add(data);
              }
            }
          } catch (e) {
            debugPrint("Skipping corrupt file: ${file.path}");
          }
        }
      }
    } catch (e) {
      debugPrint("Library Error: $e");
    }
    return downloads;
  }

  Future<bool> isMovieDownloaded(String title) async {
    final library = await getCompletedDownloads();
    for (var item in library) {
      if (item['title'] == title) return true;
    }
    return false;
  }

  Future<void> deleteMovie(String jsonPath, String filePath) async {
    try {
      if (await File(jsonPath).exists()) await File(jsonPath).delete();
      if (await File(filePath).exists()) await File(filePath).delete();
      final tasks = await FlutterDownloader.loadTasks();
      if (tasks != null) {
        final fileName = filePath.split('/').last;
        for (var t in tasks) {
          if (t.filename == fileName) {
            await FlutterDownloader.remove(
              taskId: t.taskId,
              shouldDeleteContent: false,
            );
          }
        }
      }
    } catch (e) {
      debugPrint("Error deleting: $e");
    }
  }
}

// ---------------------------------------------------------
// MOVED OUTSIDE THE CLASS - This fixes the Native Code Error
// ---------------------------------------------------------
@pragma('vm:entry-point')
void downloadCallback(String id, int status, int progress) {
  final SendPort? send = IsolateNameServer.lookupPortByName(
    'downloader_send_port',
  );
  send?.send([id, status, progress]);
}
