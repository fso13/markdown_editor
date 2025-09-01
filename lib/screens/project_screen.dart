import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown_editor/services/pdf_export_service.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import '../models/project.dart';
import '../services/file_service.dart';
import '../services/project_service.dart';
import '../widgets/markdown_toolbar.dart';
import 'package:path/path.dart' as p;

class ProjectScreen extends StatefulWidget {
  final Project project;

  const ProjectScreen({super.key, required this.project});

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  bool _isExporting = false;
  late String _selectedFilePath;
  bool _isPreviewMode = true;
  final TextEditingController _searchController = TextEditingController();
  final Map<String, TextEditingController> _fileControllers = {};
  final ProjectService _projectService = ProjectService();
  PreviewPosition _previewPosition = PreviewPosition.right;

  // Новые переменные для управления разделителем
  double _splitRatio = 0.5;
  bool _isDragging = false;
  final double _minSplitRatio = 0.2;
  final double _maxSplitRatio = 0.8;

  // Новые переменные для файловой навигации
  final List<String> _currentPathStack = [];
  final Map<String, List<FileSystemEntity>> _directoryCache = {};

  @override
  void initState() {
    super.initState();
    _selectedFilePath = widget.project.filePaths.isNotEmpty
        ? widget.project.filePaths.first
        : '';
    _initializeControllers();
    _loadCurrentFile();
    _currentPathStack.add(widget.project.directoryPath);
  }

  void _initializeControllers() {
    for (final path in widget.project.filePaths) {
      _fileControllers[path] = TextEditingController();
    }
  }

  Future<void> _loadCurrentFile() async {
    if (_selectedFilePath.isEmpty) return;

    try {
      final content = await Provider.of<FileService>(
        context,
        listen: false,
      ).readFile(_selectedFilePath);
      _fileControllers[_selectedFilePath]?.text = content;
    } catch (e) {
      _fileControllers[_selectedFilePath]?.text =
          '# ${_selectedFilePath.split('/').last}\n\n';
    }
  }

  Future<List<FileSystemEntity>> _getDirectoryContents(String path) async {
    if (_directoryCache.containsKey(path)) {
      return _directoryCache[path]!;
    }

    try {
      final directory = Directory(path);
      final contents = await directory.list().toList();
      
      // Сортируем: сначала папки, потом файлы, по алфавиту
      contents.sort((a, b) {
        if (a is Directory && b is! Directory) return -1;
        if (a is! Directory && b is Directory) return 1;
        return p.basename(a.path).compareTo(p.basename(b.path));
      });

      _directoryCache[path] = contents;
      return contents;
    } catch (e) {
      return [];
    }
  }

  String get _currentDirectory => _currentPathStack.last;

  void _navigateToDirectory(String path) {
    setState(() {
      _currentPathStack.add(path);
    });
  }

  void _navigateUp() {
    if (_currentPathStack.length > 1) {
      setState(() {
        _currentPathStack.removeLast();
      });
    }
  }

  Future<void> _createNewFile() async {
    final fileName = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return Theme(
          data: Theme.of(context),
          child: AlertDialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            title: Text(
              'Новый файл',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
            content: TextField(
              controller: controller,
              autofocus: true,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Имя файла (без .md)',
                hintText: 'мой_документ',
                labelStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                ),
                hintStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.4),
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Отмена',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, controller.text),
                child: Text(
                  'Создать',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (fileName == null || fileName.isEmpty) return;

    final newFilePath =
        '$_currentDirectory/${fileName.replaceAll('.md', '')}.md';
    await File(newFilePath).writeAsString('# $fileName\n\n');

    setState(() {
      widget.project.filePaths.add(newFilePath);
      _fileControllers[newFilePath] = TextEditingController();
      _selectedFilePath = newFilePath;
      _directoryCache.remove(_currentDirectory); // Инвалидируем кэш
    });

    await _projectService.updateProject(widget.project);
    _loadCurrentFile();
  }

  Future<void> _createNewFolder() async {
    final folderName = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return Theme(
          data: Theme.of(context),
          child: AlertDialog(
            backgroundColor: Theme.of(context).colorScheme.surface,
            title: Text(
              'Новая папка',
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            ),
            content: TextField(
              controller: controller,
              autofocus: true,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              decoration: InputDecoration(
                labelText: 'Имя папки',
                hintText: 'новая_папка',
                labelStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.6),
                ),
                hintStyle: TextStyle(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.4),
                ),
                enabledBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'Отмена',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, controller.text),
                child: Text(
                  'Создать',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (folderName == null || folderName.isEmpty) return;

    final newFolderPath = '$_currentDirectory/$folderName';
    await Directory(newFolderPath).create();

    setState(() {
      _directoryCache.remove(_currentDirectory); // Инвалидируем кэш
    });
  }

  Future<void> _saveCurrentFile() async {
    try {
      await Provider.of<FileService>(
        context,
        listen: false,
      ).writeFile(_selectedFilePath, _fileControllers[_selectedFilePath]!.text);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          content: Text(
            'Файл сохранён',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Theme.of(context).colorScheme.errorContainer,
          content: Text(
            'Ошибка сохранения: $e',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _deleteFile(String filePath) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: Theme.of(context),
        child: AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(
            'Удалить файл?',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          content: Text(
            'Файл "${filePath.split('/').last}" будет удален безвозвратно',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Отмена',
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Удалить',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await File(filePath).delete();
      setState(() {
        _fileControllers.remove(filePath);
        widget.project.filePaths.remove(filePath);
        if (_selectedFilePath == filePath) {
          _selectedFilePath = widget.project.filePaths.isNotEmpty
              ? widget.project.filePaths.first
              : '';
        }
        _directoryCache.remove(_currentDirectory); // Инвалидируем кэш
      });
    }
  }

  Future<void> _deleteFolder(String folderPath) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Theme(
        data: Theme.of(context),
        child: AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          title: Text(
            'Удалить папку?',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          content: Text(
            'Папка "${folderPath.split('/').last}" и все её содержимое будут удалены безвозвратно',
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(
                'Отмена',
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                'Удалить',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      await Directory(folderPath).delete(recursive: true);
      setState(() {
        // Удаляем файлы из проекта, которые были в этой папке
        widget.project.filePaths.removeWhere((path) => path.startsWith('$folderPath/'));
        _directoryCache.remove(_currentDirectory); // Инвалидируем кэш
      });
    }
  }

  bool get _hasUnsavedChanges {
    return false;
  }

  Future<void> _exportToPdf() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      await PdfExportService.exportMarkdownToPdf(_selectedFilePath);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            content: Text(
              'PDF успешно экспортирован',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Theme.of(context).colorScheme.errorContainer,
            content: Text(
              'Ошибка экспорта: ${e.toString()}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return WillPopScope(
      onWillPop: () async {
        if (_hasUnsavedChanges) {
          final save = await showDialog<bool>(
            context: context,
            builder: (context) => Theme(
              data: theme,
              child: AlertDialog(
                backgroundColor: colorScheme.surface,
                title: Text(
                  'Несохраненные изменения',
                  style: TextStyle(color: colorScheme.onSurface),
                ),
                content: Text(
                  'Сохранить изменения перед выходом?',
                  style: TextStyle(color: colorScheme.onSurface),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(
                      'Не сохранять',
                      style: TextStyle(color: colorScheme.primary),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      await _saveCurrentFile();
                      Navigator.pop(context, true);
                    },
                    child: Text(
                      'Сохранить',
                      style: TextStyle(color: colorScheme.primary),
                    ),
                  ),
                ],
              ),
            ),
          );
          return save ?? false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AppBar(
          backgroundColor: colorScheme.surface,
          title: Text(
            widget.project.name,
            style: textTheme.titleLarge?.copyWith(color: colorScheme.onSurface),
          ),
          actions: [
            if (_isExporting)
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colorScheme.onPrimary,
                  ),
                ),
              )
            else
              IconButton(
                icon: Icon(Icons.picture_as_pdf),
                onPressed: _exportToPdf,
                tooltip: 'Экспорт в PDF',
              ),
            IconButton(
              icon: Icon(Icons.save),
              onPressed: _saveCurrentFile,
              tooltip: 'Сохранить изменения',
            ),
            PopupMenuButton<PreviewPosition>(
              icon: Icon(Icons.splitscreen),
              tooltip: 'Режим отображения',
              color: colorScheme.surface,
              onSelected: (position) {
                setState(() {
                  _previewPosition = position;
                  if (position != PreviewPosition.full) {
                    _isPreviewMode = true;
                  }
                  if (position != PreviewPosition.disable) {
                    _isPreviewMode = false;
                  }
                  // Сброс соотношения при смене режима
                  _splitRatio = 0.5;
                });
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: PreviewPosition.full,
                  child: ListTile(
                    leading: Icon(
                      Icons.fullscreen,
                      color: colorScheme.onSurface,
                    ),
                    title: Text(
                      'Полноэкранный режим',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: PreviewPosition.right,
                  child: ListTile(
                    leading: Transform.rotate(
                      angle: 90 * (math.pi / 180),
                      child: Icon(
                        Icons.splitscreen,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    title: Text(
                      'Разделение по вертикали',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Редактор | Превью',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: PreviewPosition.bottom,
                  child: ListTile(
                    leading: Icon(
                      Icons.splitscreen_outlined,
                      color: colorScheme.onSurface,
                    ),
                    title: Text(
                      'Разделение по горизонтали',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    subtitle: Text(
                      'Редактор сверху, превью снизу',
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: PreviewPosition.disable,
                  child: ListTile(
                    leading: Icon(
                      Icons.disabled_by_default,
                      color: colorScheme.onSurface,
                    ),
                    title: Text(
                      'Отключить предпросмотр',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        floatingActionButton: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            FloatingActionButton(
              backgroundColor: colorScheme.primary,
              onPressed: _createNewFolder,
              tooltip: 'Новая папка',
              mini: true,
              child: Icon(Icons.create_new_folder, color: colorScheme.onPrimary),
            ),
            SizedBox(height: 8),
            FloatingActionButton(
              backgroundColor: colorScheme.primary,
              onPressed: _createNewFile,
              tooltip: 'Новый файл',
              child: Icon(Icons.note_add, color: colorScheme.onPrimary),
            ),
          ],
        ),
        body: Column(
          children: [
            MarkdownToolbar(onAction: (action) => _handleToolbarAction(action)),
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 280,
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      border: Border(
                        right: BorderSide(color: colorScheme.outline),
                      ),
                    ),
                    child: Column(
                      children: [
                        // Хлебные крошки для навигации
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Row(
                            children: [
                              if (_currentPathStack.length > 1)
                                IconButton(
                                  icon: Icon(Icons.arrow_back,
                                      size: 20, color: colorScheme.onSurface),
                                  onPressed: _navigateUp,
                                  tooltip: 'Назад',
                                ),
                              Expanded(
                                child: Text(
                                  p.basename(_currentDirectory),
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: TextField(
                            controller: _searchController,
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest,
                              hintText: 'Поиск файлов...',
                              prefixIcon: Icon(
                                Icons.search,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide.none,
                              ),
                              hintStyle: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant.withOpacity(
                                  0.6,
                                ),
                              ),
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16,
                              ),
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                        Expanded(
                          child: FutureBuilder<List<FileSystemEntity>>(
                            future: _getDirectoryContents(_currentDirectory),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return Center(child: CircularProgressIndicator());
                              }

                              if (snapshot.hasError) {
                                return Center(
                                  child: Text(
                                    'Ошибка загрузки',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.error,
                                    ),
                                  ),
                                );
                              }

                              final contents = snapshot.data ?? [];
                              final searchText = _searchController.text.toLowerCase();

                              final filteredContents = contents.where((entity) {
                                final name = p.basename(entity.path).toLowerCase();
                                return searchText.isEmpty || name.contains(searchText);
                              }).toList();

                              return ListView.builder(
                                itemCount: filteredContents.length,
                                itemBuilder: (context, index) {
                                  final entity = filteredContents[index];
                                  final isDirectory = entity is Directory;
                                  final fileName = p.basename(entity.path);
                                  final isSelected = !isDirectory && entity.path == _selectedFilePath;

                                  return Material(
                                    color: isSelected
                                        ? colorScheme.primaryContainer
                                        : colorScheme.surface,
                                    child: ListTile(
                                      leading: Icon(
                                        isDirectory ? Icons.folder : Icons.description,
                                        color: isSelected
                                            ? colorScheme.onPrimaryContainer
                                            : (isDirectory 
                                                ? colorScheme.primary 
                                                : colorScheme.onSurface),
                                      ),
                                      title: Text(
                                        fileName,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: isSelected
                                              ? colorScheme.onPrimaryContainer
                                              : colorScheme.onSurface,
                                        ),
                                      ),
                                      onTap: () {
                                        if (isDirectory) {
                                          _navigateToDirectory(entity.path);
                                        } else {
                                          if (_selectedFilePath != entity.path) {
                                            setState(() {
                                              _selectedFilePath = entity.path;
                                              _loadCurrentFile();
                                            });
                                          }
                                        }
                                      },
                                      trailing: IconButton(
                                        icon: Icon(
                                          Icons.delete,
                                          size: 18,
                                          color: isSelected
                                              ? colorScheme.onPrimaryContainer
                                              : colorScheme.onSurface,
                                        ),
                                        onPressed: () => isDirectory
                                            ? _deleteFolder(entity.path)
                                            : _deleteFile(entity.path),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Builder(
                      builder: (context) {
                        if (_selectedFilePath.isEmpty) {
                          return Center(
                            child: Text(
                              'Выберите файл или создайте новый',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurface,
                              ),
                            ),
                          );
                        }

                        switch (_previewPosition) {
                          case PreviewPosition.full:
                            return ListenableBuilder(
                              listenable: _fileControllers[_selectedFilePath]!,
                              builder: (context, _) {
                                return Container(
                                  color: colorScheme.surface,
                                  child: Markdown(
                                    data:
                                        _fileControllers[_selectedFilePath]
                                            ?.text ??
                                        '',
                                    styleSheet: _buildMarkdownStyleSheet(
                                      context,
                                    ),
                                  ),
                                );
                              },
                            );
                          case PreviewPosition.right:
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                return Row(
                                  children: [
                                    // Редактор
                                    SizedBox(
                                      width:
                                          constraints.maxWidth * _splitRatio -
                                          2,
                                      child: Container(
                                        color: colorScheme.surface,
                                        child: TextField(
                                          controller:
                                              _fileControllers[_selectedFilePath],
                                          maxLines: null,
                                          expands: true,
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: colorScheme.onSurface,
                                          ),
                                          decoration: InputDecoration(
                                            border: InputBorder.none,
                                            contentPadding: EdgeInsets.all(16),
                                            hintText:
                                                'Начните писать Markdown текст...',
                                            hintStyle: textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: colorScheme.onSurface
                                                      .withOpacity(0.5),
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Разделитель
                                    MouseRegion(
                                      cursor: SystemMouseCursors.resizeColumn,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        onPanStart: (details) =>
                                            setState(() => _isDragging = true),
                                        onPanUpdate: (details) {
                                          setState(() {
                                            final newRatio =
                                                _splitRatio +
                                                details.delta.dx /
                                                    constraints.maxWidth;
                                            _splitRatio = newRatio.clamp(
                                              _minSplitRatio,
                                              _maxSplitRatio,
                                            );
                                          });
                                        },
                                        onPanEnd: (details) =>
                                            setState(() => _isDragging = false),
                                        child: Container(
                                          width: 4,
                                          color: _isDragging
                                              ? colorScheme.primary.withOpacity(
                                                  0.5,
                                                )
                                              : colorScheme.outline,
                                        ),
                                      ),
                                    ),
                                    // Превью
                                    Expanded(
                                      child: ListenableBuilder(
                                        listenable:
                                            _fileControllers[_selectedFilePath]!,
                                        builder: (context, _) {
                                          return Container(
                                            color: colorScheme.surface,
                                            child: Markdown(
                                              data:
                                                  _fileControllers[_selectedFilePath]
                                                      ?.text ??
                                                  '',
                                              styleSheet:
                                                  _buildMarkdownStyleSheet(
                                                    context,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          case PreviewPosition.bottom:
                            return LayoutBuilder(
                              builder: (context, constraints) {
                                return Column(
                                  children: [
                                    // Редактор
                                    SizedBox(
                                      height:
                                          constraints.maxHeight * _splitRatio -
                                          2,
                                      child: Container(
                                        color: colorScheme.surface,
                                        child: TextField(
                                          controller:
                                              _fileControllers[_selectedFilePath],
                                          maxLines: null,
                                          expands: true,
                                          style: textTheme.bodyMedium?.copyWith(
                                            color: colorScheme.onSurface,
                                          ),
                                          decoration: InputDecoration(
                                            border: InputBorder.none,
                                            contentPadding: EdgeInsets.all(16),
                                            hintText:
                                                'Начните писать Markdown текст...',
                                            hintStyle: textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: colorScheme.onSurface
                                                      .withOpacity(0.5),
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Разделитель
                                    MouseRegion(
                                      cursor: SystemMouseCursors.resizeRow,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.translucent,
                                        onPanStart: (details) =>
                                            setState(() => _isDragging = true),
                                        onPanUpdate: (details) {
                                          setState(() {
                                            final newRatio =
                                                _splitRatio +
                                                details.delta.dy /
                                                    constraints.maxHeight;
                                            _splitRatio = newRatio.clamp(
                                              _minSplitRatio,
                                              _maxSplitRatio,
                                            );
                                          });
                                        },
                                        onPanEnd: (details) =>
                                            setState(() => _isDragging = false),
                                        child: Container(
                                          height: 4,
                                          color: _isDragging
                                              ? colorScheme.primary.withOpacity(
                                                  0.5,
                                                )
                                              : colorScheme.outline,
                                        ),
                                      ),
                                    ),
                                    // Превью
                                    Expanded(
                                      child: ListenableBuilder(
                                        listenable:
                                            _fileControllers[_selectedFilePath]!,
                                        builder: (context, _) {
                                          return Container(
                                            color: colorScheme.surface,
                                            child: Markdown(
                                              data:
                                                  _fileControllers[_selectedFilePath]
                                                      ?.text ??
                                                  '',
                                              styleSheet:
                                                  _buildMarkdownStyleSheet(
                                                    context,
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                );
                              },
                            );
                          case PreviewPosition.disable:
                            return Container(
                              color: colorScheme.surface,
                              child: TextField(
                                controller: _fileControllers[_selectedFilePath],
                                maxLines: null,
                                expands: true,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.all(16),
                                  hintText: 'Начните писать Markdown текст...',
                                  hintStyle: textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurface.withOpacity(
                                      0.5,
                                    ),
                                  ),
                                ),
                              ),
                            );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _wrapLine(String text, int start, int end, String prefix) {
    final lines = text.split('\n');
    int currentPos = 0;
    int lineIndex = 0;

    for (; lineIndex < lines.length; lineIndex++) {
      if (currentPos >= start && currentPos <= end) {
        lines[lineIndex] = prefix + lines[lineIndex];
      }
      currentPos += lines[lineIndex].length + 1;
    }

    return lines.join('\n');
  }

  String _wrapSelection(
    String text,
    int start,
    int end,
    String prefix,
    String suffix,
  ) {
    if (start == end) {
      return text.substring(0, start) + prefix + suffix + text.substring(start);
    } else {
      return text.substring(0, start) +
          prefix +
          text.substring(start, end) +
          suffix +
          text.substring(end);
    }
  }

  void _handleToolbarAction(String action) {
    final controller = _fileControllers[_selectedFilePath];
    if (controller == null) return;

    final selection = controller.selection;
    final text = controller.text;
    final base = selection.start;
    final extent = selection.end;

    String newText;
    int newCursorPosition;

    switch (action) {
      case 'heading':
        newText = _wrapLine(text, base, base, '# ');
        newCursorPosition = base + 2;
        break;
      case 'bold':
        newText = _wrapSelection(text, base, extent, '**', '**');
        newCursorPosition = base + 2;
        break;
      case 'italic':
        newText = _wrapSelection(text, base, extent, '_', '_');
        newCursorPosition = base + 1;
        break;
      case 'link':
        newText = _wrapSelection(text, base, extent, '[', '](url)');
        newCursorPosition = base + 1;
        break;
      case 'image':
        newText = _wrapSelection(text, base, extent, '![', '](image-url)');
        newCursorPosition = base + 2;
        break;
      case 'code':
        newText = _wrapSelection(text, base, extent, '`', '`');
        newCursorPosition = base + 1;
        break;
      case 'quote':
        newText = _wrapLine(text, base, extent, '> ');
        newCursorPosition = base + 2;
        break;
      case 'list':
        newText = _wrapLine(text, base, extent, '- ');
        newCursorPosition = base + 2;
        break;
      case 'numbered':
        newText = _wrapLine(text, base, extent, '1. ');
        newCursorPosition = base + 3;
        break;
      default:
        return;
    }

    setState(() {
      controller.text = newText;
      controller.selection = TextSelection.collapsed(offset: newCursorPosition);
    });
  }

  MarkdownStyleSheet _buildMarkdownStyleSheet(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return MarkdownStyleSheet(
      p: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
        height: 1.5,
      ),
      h1: textTheme.displaySmall?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.bold,
      ),
      h2: textTheme.headlineMedium?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.bold,
      ),
      h3: textTheme.headlineSmall?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.bold,
      ),
      h4: textTheme.titleLarge?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.bold,
      ),
      h5: textTheme.titleMedium?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.bold,
      ),
      h6: textTheme.titleSmall?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.bold,
      ),
      a: TextStyle(
        color: colorScheme.primary,
        decoration: TextDecoration.underline,
      ),
      listBullet: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
      ),
      listIndent: 24.0,
      code: TextStyle(
        backgroundColor: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        color: colorScheme.onSurfaceVariant,
        fontFamily: 'RobotoMono',
        fontSize: 14,
      ),
      codeblockPadding: const EdgeInsets.all(16),
      codeblockDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(4),
      ),
      blockquote: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface.withOpacity(0.8),
      ),
      blockquotePadding: const EdgeInsets.symmetric(horizontal: 16),
      blockquoteDecoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.3),
        border: Border(left: BorderSide(color: colorScheme.primary, width: 4)),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: colorScheme.outline.withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      tableHead: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.bold,
      ),
      tableBody: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface,
      ),
      tableBorder: TableBorder.all(
        color: colorScheme.outline.withOpacity(0.5),
        width: 1,
      ),
      tableCellsPadding: const EdgeInsets.all(8),
      tableCellsDecoration: BoxDecoration(color: colorScheme.surface),
      checkbox: textTheme.bodyMedium?.copyWith(color: colorScheme.primary),
      listBulletPadding: const EdgeInsets.only(right: 4),
      strong: TextStyle(
        fontWeight: FontWeight.bold,
        color: colorScheme.onSurface,
      ),
      em: TextStyle(
        fontStyle: FontStyle.italic,
        color: colorScheme.onSurface,
      ),
      del: TextStyle(
        decoration: TextDecoration.lineThrough,
        color: colorScheme.onSurface.withOpacity(0.6),
      ),
      blockSpacing: 16.0,
      textScaleFactor: 1.0,
    );
  }

  @override
  void dispose() {
    for (final controller in _fileControllers.values) {
      controller.dispose();
    }
    _searchController.dispose();
    super.dispose();
  }
}

enum PreviewPosition { full, right, bottom, disable }