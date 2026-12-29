import 'dart:io';
import 'package:path_provider/path_provider.dart';

class FileUtils {
  FileUtils._();

  static Future<String> getAppDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    return dir.path;
  }

  static Future<String> getExportDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory('${dir.path}/exports');
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    return exportDir.path;
  }

  static Future<String> getThumbnailDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    final thumbDir = Directory('${dir.path}/thumbnails');
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }
    return thumbDir.path;
  }

  static Future<String> getCacheDirectory() async {
    final dir = await getTemporaryDirectory();
    return dir.path;
  }

  static Future<String> createProjectDirectory(String projectId) async {
    final appDir = await getAppDirectory();
    final projectDir = Directory('$appDir/projects/$projectId');
    if (!await projectDir.exists()) {
      await projectDir.create(recursive: true);
    }
    return projectDir.path;
  }

  static String generateId() => DateTime.now().millisecondsSinceEpoch.toString();

  static String getFileExtension(String filePath) {
    return filePath.split('.').last.toLowerCase();
  }

  static Future<bool> ensureDirectoryExists(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
      return true;
    }
    return false;
  }
}
