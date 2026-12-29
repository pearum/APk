import 'package:flutter_riverpod/flutter_riverpod.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  Future<void> init() async {}

  Future<void> showExportProgress(
    int id,
    String title,
    String body,
    int progress,
    int maxProgress,
  ) async {}

  Future<void> updateExportProgress(
      int id, int progress, int maxProgress) async {}

  Future<void> showExportComplete(String message) async {}

  Future<void> showExportFailed(String error) async {}
}

final notificationServiceProvider = Provider((ref) => NotificationService());
