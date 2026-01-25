/* import 'dart:async';
import 'dart:io';

import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:path_provider/path_provider.dart';
import 'package:mo7spa/core/services/alerts.dart';

class DownloadService {
  static Future<void> init() async {
    await FlutterDownloader.initialize(debug: true, ignoreSsl: true);
  }

  static Future<void> downloadFile(String url) async {
    downloadFilesSequentially([url]);
  }

  static Future<void> downloadFiles(List<String> urls) async {
    downloadFilesSequentially(urls);
  }

  static Future<void> downloadFilesSequentially(List<String> urls) async {
    final dir = await getApplicationDocumentsDirectory();

    for (var url in urls) {
      final fileName = url.split('/').last;
      final filePath = "${dir.path}/$fileName";
      final file = File(filePath);

      if (await file.exists()) {
        Alerts.floatingSnackbar("File already exists");
        continue;
      }

      final taskId = await FlutterDownloader.enqueue(
        url: url,
        savedDir: dir.path,
        fileName: fileName,
        showNotification: true,
        openFileFromNotification: true,
      );

      // Wait for this file to complete before starting the next
      await _waitForCompletion(taskId ?? '', fileName);
    }
  }

  static Future<void> _waitForCompletion(String taskId, String fileName) async {
    final completer = Completer<void>();

    FlutterDownloader.registerCallback((id, status, progress) {
      if (id == taskId) {
        if (status == DownloadTaskStatus.running.index) {
        } else if (status == DownloadTaskStatus.complete.index) {
          if (!completer.isCompleted) completer.complete();
        } else if (status == DownloadTaskStatus.failed.index) {
          if (!completer.isCompleted) completer.complete();
        }
      }
    });

    return completer.future;
  }
}
 */
