import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/project.dart';
import 'package:path/path.dart' as p;

class ProjectService {
  static const String _projectsKey = 'saved_projects';
  final Uuid _uuid = Uuid();

  Future<Project> importDirectoryProject(String name, String projectDir) async {
    await Directory(projectDir).create(recursive: true);

    final newProject = Project(
      id: _uuid.v4(),
      name: name,
      directoryPath: projectDir,
      createdAt: DateTime.now(),
      filePaths: await _getFilePaths(projectDir),
    );

    await _saveProject(newProject);
    return newProject;
  }

  Future<List<String>> _getFilePaths(String directoryPath) async {
    final dir = Directory(directoryPath);
    List<String> filePaths = [];

    try {
      await for (var entity in dir.list(recursive: false)) {
        if (entity is File) {
          if (p.extension(entity.path).contains('md')) {
            filePaths.add(entity.path);
          }
        } else {
          filePaths.addAll(await _getFilePaths(entity.path));
        }
      }
    } catch (e) {
      print('Ошибка: $e');
    }

    return filePaths;
  }

  Future<List<Project>> loadProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final projectsJson = prefs.getStringList(_projectsKey) ?? [];
      return projectsJson
          .map((json) => Project.fromJson(jsonDecode(json)))
          .toList();
    } catch (e) {
      print('Error loading projects: $e');
      return [];
    }
  }

  Future<Project> createProject(String name) async {
    final dir = await getApplicationDocumentsDirectory();
    final projectDir = '${dir.path}/projects/${_uuid.v4()}';
    await Directory(projectDir).create(recursive: true);

    final newProject = Project(
      id: _uuid.v4(),
      name: name,
      directoryPath: projectDir,
      createdAt: DateTime.now(),
      filePaths: ['$projectDir/main.md'],
    );

    await _saveProject(newProject);
    return newProject;
  }

  Future<void> updateProject(Project project) async {
    final prefs = await SharedPreferences.getInstance();
    final projects = await loadProjects();
    final index = projects.indexWhere((p) => p.id == project.id);

    if (index != -1) {
      projects[index] = project;
      await prefs.setStringList(
        _projectsKey,
        projects.map((p) => jsonEncode(p.toJson())).toList(),
      );
    }
  }

  Future<void> deleteProject(String projectId, bool deleteFiles) async {
    final prefs = await SharedPreferences.getInstance();
    final projects = await loadProjects();

    if (deleteFiles) {
      // Удаляем файлы проекта
      final dir = Directory(
        projects.firstWhere((p) => p.id == projectId).directoryPath,
      );
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    }

    projects.removeWhere((p) => p.id == projectId);
    await prefs.setStringList(
      _projectsKey,
      projects.map((p) => jsonEncode(p.toJson())).toList(),
    );
  }

  Future<void> _saveProject(Project project) async {
    final prefs = await SharedPreferences.getInstance();
    final projects = await loadProjects();
    projects.add(project);
    await prefs.setStringList(
      _projectsKey,
      projects.map((p) => jsonEncode(p.toJson())).toList(),
    );
  }

  Future<void> renameProject(String projectId, String newName) async {
    final prefs = await SharedPreferences.getInstance();
    final projects = await loadProjects();
    final index = projects.indexWhere((p) => p.id == projectId);

    if (index != -1) {
      // Создаем обновленный проект с новым именем
      final updatedProject = projects[index].copyWith(name: newName);
      projects[index] = updatedProject;

      await prefs.setStringList(
        _projectsKey,
        projects.map((p) => jsonEncode(p.toJson())).toList(),
      );
    } else {
      throw Exception('Project not found');
    }
  }
}
