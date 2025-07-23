import 'package:flutter/material.dart';

class MarkdownToolbar extends StatelessWidget {
  final ValueChanged<String> onAction;

  const MarkdownToolbar({Key? key, required this.onAction}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildButton(Icons.title, 'heading', 'Heading'),
          _buildButton(Icons.format_bold, 'bold', 'Bold'),
          _buildButton(Icons.format_italic, 'italic', 'Italic'),
          _buildButton(Icons.link, 'link', 'Link'),
          _buildButton(Icons.image, 'image', 'Image'),
          _buildButton(Icons.code, 'code', 'Code'),
          _buildButton(Icons.format_quote, 'quote', 'Quote'),
          _buildButton(Icons.format_list_bulleted, 'list', 'List'),
          _buildButton(Icons.format_list_numbered, 'numbered', 'Numbered List'),
        ],
      ),
    );
  }

  Widget _buildButton(IconData icon, String action, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        icon: Icon(icon),
        onPressed: () => onAction(action),
      ),
    );
  }
}