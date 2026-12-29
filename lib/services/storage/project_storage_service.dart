import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../core/models/project_model.dart';
import 'project_model_adapter.dart';

class ProjectStorageService {
  static ProjectStorageService? _instance;
  static ProjectStorageService get instance => _instance ??= ProjectStorageService._();

  static const String _projectBoxName = 'projects';
  static const String _recentBoxName = 'recent_projects';

  late Box<ProjectModel> _projectBox;
  late Box<List<String>> _recentBox;
  bool _initialized = false;

  ProjectStorageService._();

  Future<void> init() async {
    if (_initialized) return;
    await Hive.initFlutter();
    Hive.registerAdapter(ProjectModelAdapter());
    Hive.registerAdapter(TrackModelAdapter());
    Hive.registerAdapter(ClipModelAdapter());
    Hive.registerAdapter(KeyframeModelAdapter());
    Hive.registerAdapter(AudioClipModelAdapter());
    Hive.registerAdapter(TextLayerModelAdapter());
    Hive.registerAdapter(StickerModelAdapter());
    Hive.registerAdapter(TransitionModelAdapter());
    Hive.registerAdapter(FilterModelAdapter());
    Hive.registerAdapter(ExportSettingsModelAdapter());
    _projectBox = await Hive.openBox<ProjectModel>(_projectBoxName);
    _recentBox = await Hive.openBox<List<String>>(_recentBoxName);
    _initialized = true;
  }

  Future<void> saveProject(ProjectModel project) async {
    if (!_initialized) await init();
    await _projectBox.put(project.id, project);
  }

  ProjectModel? getProject(String id) {
    if (!_initialized) return null;
    return _projectBox.get(id);
  }

  List<ProjectModel> getAllProjects() {
    if (!_initialized) return [];
    return _projectBox.values.toList().reversed.toList();
  }

  Future<void> deleteProject(String id) async {
    if (!_initialized) await init();
    await _projectBox.delete(id);
  }

  Future<ProjectModel> duplicateProject(String id) async {
    if (!_initialized) await init();
    final project = _projectBox.get(id);
    if (project != null) {
      final newProject = project.copyWith(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: '${project.name} (Copy)',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _projectBox.put(newProject.id, newProject);
      await addToRecent(newProject.id);
      return newProject;
    }
    throw Exception('Project not found');
  }

  Future<void> addToRecent(String projectId) async {
    if (!_initialized) await init();
    List<String> recent = _recentBox.get('recent') ?? [];
    recent.remove(projectId);
    recent.insert(0, projectId);
    if (recent.length > 20) recent = recent.take(20).toList();
    await _recentBox.put('recent', recent);
  }

  List<String> getRecentProjects() {
    if (!_initialized) return [];
    return _recentBox.get('recent') ?? [];
  }

  Future<void> clearRecent() async {
    if (!_initialized) await init();
    await _recentBox.put('recent', []);
  }
}

final projectStorageServiceProvider = Provider((ref) => ProjectStorageService.instance);
