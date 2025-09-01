import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:markdown_editor/models/app_settings.dart';
import 'package:markdown_editor/screens/settings_screen.dart';
import 'package:markdown_editor/services/app_settings.dart';
import 'package:provider/provider.dart';
import '../models/project.dart';
import '../services/project_service.dart';
import 'project_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Project>> _projectsFuture;
  final ProjectService _projectService = ProjectService();

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  void _loadProjects() {
    setState(() {
      _projectsFuture = _projectService.loadProjects();
    });
  }

  Future<void> _createNewProject() async {
    final projectName = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Новый проект'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Название проекта',
              hintText: 'Мой проект',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Создать'),
            ),
          ],
        );
      },
    );

    if (projectName == null || projectName.isEmpty) return;

    try {
      final project = await _projectService.createProject(projectName);
      _openProject(project);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка создания проекта: $e')));
    }
  }

  Future<void> _renameProject(Project project) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController(text: project.name);
        return AlertDialog(
          title: const Text('Переименовать проект'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Новое название'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Сохранить'),
            ),
          ],
        );
      },
    );

    if (newName == null || newName.isEmpty || newName == project.name) return;

    try {
      await _projectService.renameProject(project.id, newName);
      _loadProjects();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Проект успешно переименован')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка переименования проекта: $e')),
      );
    }
  }

  void _openProject(Project project) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ProjectScreen(project: project)),
    ).then((_) => _loadProjects());
  }

  Future<void> _deleteProject(
    Project project, {
    bool deleteFiles = false,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить проект?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Проект "${project.name}" будет ${deleteFiles ? 'полностью удален вместе с файлами' : 'удален только из настроек'}',
            ),
            if (!deleteFiles) const SizedBox(height: 8),
            if (!deleteFiles)
              const Text(
                'Файлы проекта останутся на устройстве',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            const SizedBox(height: 16),
            CheckboxListTile(
              title: const Text('Удалить файлы проекта'),
              value: deleteFiles,
              onChanged: (value) {
                Navigator.pop(context, false); // Закрываем текущий диалог
                _deleteProject(
                  project,
                  deleteFiles: value ?? false,
                ); // Открываем новый с обновленным параметром
              },
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // Удаляем проект из настроек
        await _projectService.deleteProject(project.id, deleteFiles);
        _loadProjects();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              deleteFiles
                  ? 'Проект и файлы успешно удалены'
                  : 'Проект удален из настроек (файлы сохранены)',
            ),
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка удаления проекта: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _openProjectFolder(Project project) async {
    final uri = Uri.file(project.directoryPath);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть папку: ${project.directoryPath}'),
        ),
      );
    }
  }

  Future<void> _importFolder() async {
    try {
      final directory = await FilePicker.platform.getDirectoryPath();

      if (directory != null && directory.isNotEmpty) {
        // Получаем имя папки по умолчанию
        final defaultName = directory.split(Platform.pathSeparator).last;

        // Запрашиваем название проекта
        final projectName = await showDialog<String>(
          context: context,
          builder: (context) {
            final controller = TextEditingController(text: defaultName);
            return AlertDialog(
              title: const Text('Импортировать папку'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Введите название для нового проекта:'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Название проекта',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Отмена'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, controller.text),
                  child: const Text('Импортировать'),
                ),
              ],
            );
          },
        );

        if (projectName == null || projectName.isEmpty) return;

        try {
          final project = await _projectService.importDirectoryProject(
            projectName,
            directory,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Папка "$projectName" успешно импортирована'),
            ),
          );
          _openProject(project);
        } catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Ошибка создания проекта: $e')),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка при импорте: ${e.toString()}')),
      );
    }
  }

  void _openSettings(
    BuildContext context,
    AppSettingsService settingsService,
  ) async {
    final updatedSettings = await Navigator.push<AppSettings>(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );

    if (updatedSettings != null) {
      await settingsService.updateSettings(updatedSettings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsService = Provider.of<AppSettingsService>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Мои проекты')),
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            FloatingActionButton(
              onPressed: () => _openSettings(context, settingsService),
              heroTag: 'settings',
              tooltip: 'Настройки',
              child: const Icon(Icons.settings),
            ),
            Row(
              children: [
                FloatingActionButton(
                  onPressed: _importFolder,
                  heroTag: 'import',
                  tooltip: 'Импортировать папку',
                  child: const Icon(Icons.create_new_folder),
                ),
                const SizedBox(width: 16),
                FloatingActionButton(
                  onPressed: _createNewProject,
                  heroTag: 'create',
                  tooltip: 'Новый проект',
                  child: const Icon(Icons.add),
                ),
              ],
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<Project>>(
        future: _projectsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  const Text('Ошибка загрузки проектов'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _loadProjects,
                    child: const Text('Повторить попытку'),
                  ),
                ],
              ),
            );
          }

          final projects = snapshot.data ?? [];
          if (projects.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.folder_open, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('Нет созданных проектов'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _createNewProject,
                    child: const Text('Создать первый проект'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: projects.length,
            itemBuilder: (context, index) {
              final project = projects[index];
              return ListTile(
                leading: const Icon(Icons.folder),
                title: Text(project.name),
                subtitle: Text(
                  'Файлов: ${project.filePaths.length}',
                  style: const TextStyle(color: Colors.grey),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit),
                      onPressed: () => _renameProject(project),
                      tooltip: 'Переименовать проект',
                    ),
                    IconButton(
                      icon: const Icon(Icons.folder_open),
                      onPressed: () => _openProjectFolder(project),
                      tooltip: 'Открыть папку проекта',
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: () => _deleteProject(project),
                      tooltip: 'Удалить проект',
                    ),
                  ],
                ),
                onTap: () => _openProject(project),
              );
            },
          );
        },
      ),
    );
  }
}
