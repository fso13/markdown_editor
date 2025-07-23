import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import '../services/file_service.dart';

class EditorScreen extends StatefulWidget {
  final String filePath;

  const EditorScreen({
    Key? key,
    required this.filePath,
  }) : super(key: key);

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isChanged = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _loadFile();
    _controller.addListener(() {
      if (!_isChanged) setState(() => _isChanged = true);
    });
  }

  @override
  void didUpdateWidget(covariant EditorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filePath != widget.filePath) {
      _loadFile();
    }
  }

  Future<void> _loadFile() async {
    try {
      final content = await Provider.of<FileService>(context, listen: false)
          .readFile(widget.filePath);
      _controller.text = content;
      setState(() => _isChanged = false);
    } catch (e) {
      _controller.text = '## Новый документ\n\n';
    }
  }

  Future<void> _saveFile() async {
    try {
      await Provider.of<FileService>(context, listen: false)
          .writeFile(widget.filePath, _controller.text);
      setState(() => _isChanged = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Файл сохранён')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка сохранения: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_isChanged)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.amber[100],
            child: Row(
              children: [
                const Text('Есть несохранённые изменения'),
                const Spacer(),
                TextButton(
                  onPressed: _saveFile,
                  child: const Text('СОХРАНИТЬ'),
                ),
              ],
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _controller,
              focusNode: _focusNode,
              maxLines: null,
              expands: true,
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: 'Начните писать Markdown текст...',
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }
}