import 'dart:io';

class FileService {
  Future<String> readFile(String path) async {
    try {
      final file = File(path);
      return await file.readAsString();
    } catch (e) {
      throw Exception('Ошибка чтения файла: $e');
    }
  }

  Future<void> writeFile(String path, String content) async {
    try {
      final file = File(path);
      await file.writeAsString(content, flush: true);
    } catch (e) {
      throw Exception('Ошибка записи файла: $e');
    }
  }
}