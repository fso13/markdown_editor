class Project {
  final String id;
  final String name;
  final String directoryPath;
  final DateTime createdAt;
  final List<String> filePaths;

  Project({
    required this.id,
    required this.name,
    required this.directoryPath,
    required this.createdAt,
    required this.filePaths,
  });

  Project copyWith({
    String? id,
    String? name,
    String? directoryPath,
    DateTime? createdAt,
    List<String>? filePaths,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      directoryPath: directoryPath ?? this.directoryPath,
      createdAt: createdAt ?? this.createdAt,
      filePaths: filePaths ?? this.filePaths,
    );
  }

  String get mainFilePath => filePaths.isNotEmpty ? filePaths.first : '';

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(
      id: json['id'],
      name: json['name'],
      directoryPath: json['directoryPath'],
      createdAt: DateTime.parse(json['createdAt']),
      filePaths: List<String>.from(json['filePaths']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'directoryPath': directoryPath,
    'createdAt': createdAt.toIso8601String(),
    'filePaths': filePaths,
  };
}
