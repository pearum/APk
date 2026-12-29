import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_palette.dart';
import '../../../core/models/project_model.dart';
import '../../../core/models/track_model.dart';
import '../../../core/models/clip_model.dart';
import '../../../core/models/export_settings_model.dart';
import '../../../core/utils/file_utils.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/format_utils.dart';
import '../../services/storage/project_storage_service.dart';
import '../editor/editor_state.dart';

class ProjectManager {
  static final ProjectManager _instance = ProjectManager._();
  factory ProjectManager() => _instance;
  ProjectManager._();

  final Uuid _uuid = const Uuid();
  final ProjectStorageService _storage = ProjectStorageService.instance;

  Future<ProjectModel> createProject({
    required String name,
    int width = 1920,
    int height = 1080,
    double fps = 30.0,
  }) async {
    final projectId = _uuid.v4();
    final projectPath = await FileUtils.createProjectDirectory(projectId);
    final now = DateTime.now();

    final project = ProjectModel(
      id: projectId,
      name: name,
      projectPath: projectPath,
      thumbnailPath: '',
      duration: 0,
      width: width,
      height: height,
      fps: fps,
      tracks: _createDefaultTracks(),
      createdAt: now,
      updatedAt: now,
    );

    await _storage.saveProject(project);
    await _storage.addToRecent(projectId);

    return project;
  }

  List<TrackModel> _createDefaultTracks() {
    return [
      const TrackModel(id: 'video_1', type: TrackType.video, name: 'V1'),
      const TrackModel(id: 'overlay_1', type: TrackType.overlay, name: 'O1'),
      const TrackModel(
        id: 'audio_1',
        type: TrackType.audio,
        name: 'A1',
        volume: 1.0,
      ),
      const TrackModel(id: 'text_1', type: TrackType.text, name: 'T1'),
      const TrackModel(id: 'sticker_1', type: TrackType.sticker, name: 'S1'),
    ];
  }

  Future<void> loadProject(String projectId) async {
    final project = _storage.getProject(projectId);
    if (project == null) {
      throw Exception('Project not found');
    }
  }

  Future<void> saveProject(ProjectModel project) async {
    await _storage.saveProject(project);
  }

  Future<void> deleteProject(String projectId) async {
    final project = _storage.getProject(projectId);
    if (project != null && project.projectPath.isNotEmpty) {
      // Delete project directory
      // await Directory(project.projectPath).delete(recursive: true);
    }
    await _storage.deleteProject(projectId);
  }

  Future<ProjectModel> duplicateProject(String projectId) async {
    return _storage.duplicateProject(projectId);
  }

  List<ProjectModel> getRecentProjects() {
    final projectIds = _storage.getRecentProjects();
    final projects = <ProjectModel>[];
    for (final id in projectIds) {
      final project = _storage.getProject(id);
      if (project != null) projects.add(project);
    }
    return projects;
  }

  List<ProjectModel> getAllProjects() {
    return _storage.getAllProjects();
  }

  void autoSave(ProjectModel project) {
    // Debounced auto-save
    _storage.saveProject(project);
  }
}

class ProjectListScreen extends ConsumerWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Projects'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showNewProjectDialog(context, ref),
            splashRadius: 20,
          ),
        ],
      ),
      body: Consumer(
        builder: (context, ref, _) {
          final projects = ProjectManager().getRecentProjects();

          if (projects.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.videocam_off,
                    size: 64,
                    color: AppPalette.textHint,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No projects yet',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppPalette.textHint),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => _showNewProjectDialog(context, ref),
                    child: const Text('Create Project'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: projects.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return const SizedBox(height: 8);
              }
              final project = projects[index - 1];
              return _ProjectCard(
                project: project,
                onTap: () {
                  // Navigate to editor
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showNewProjectDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Project'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(hintText: 'Enter project name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                // Create project
                Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

// Workaround: use Icons.videocam_off directly
class _Tools {
  static const videocam_off = Icons.videocam_off;
}

class _ProjectCard extends StatelessWidget {
  final ProjectModel project;
  final VoidCallback onTap;

  const _ProjectCard({required this.project, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 80,
                height: 45,
                decoration: BoxDecoration(
                  color: AppPalette.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: project.thumbnailPath.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(project.thumbnailPath),
                          fit: BoxFit.cover,
                        ),
                      )
                    : const Icon(
                        Icons.videocam,
                        color: AppPalette.primary,
                        size: 32,
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${project.tracks.length} tracks • ${FormatUtils.formatDurationDetailed(project.duration)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppPalette.textHint,
                          ),
                    ),
                    Text(
                      'Updated: ${FormatUtils.formatDurationDetailed(project.updatedAt.millisecondsSinceEpoch / 1000)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppPalette.textHint,
                          ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppPalette.textHint),
            ],
          ),
        ),
      ),
    );
  }
}
