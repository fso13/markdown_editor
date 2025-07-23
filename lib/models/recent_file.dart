// models/recent_file.dart
class RecentFile {
  final String path;
  final DateTime lastOpened;

  RecentFile({
    required this.path,
    required this.lastOpened,
  });

  factory RecentFile.fromJson(Map<String, dynamic> json) {
    return RecentFile(
      path: json['path'],
      lastOpened: DateTime.parse(json['lastOpened']),
    );
  }

  Map<String, dynamic> toJson() => {
    'path': path,
    'lastOpened': lastOpened.toIso8601String(),
  };
}