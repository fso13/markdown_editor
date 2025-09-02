import 'dart:io';
import 'package:markdown_editor/services/printing_pdf_generator.dart';
import 'package:file_picker/file_picker.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:path/path.dart' as p;

class PdfExportService {
  static Future<void> exportMarkdownToPdf(String inputPath) async {
    try {
      // 2. Чтение Markdown файла
      final file = File(inputPath);
      if (!await file.exists()) throw Exception("Файл не найден");
      final markdownContent = await file.readAsString();

      // 3. Конвертация Markdown → HTML
      final htmlContent = md.markdownToHtml(
        markdownContent,
        extensionSet: md.ExtensionSet.gitHubFlavored,
      );

      final outputPath = await FilePicker.platform.saveFile(
        fileName: '${p.basenameWithoutExtension(inputPath)}.pdf',
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (outputPath != null) {
        PrintingPdfGenerator.generatePdfFromHtml(
          htmlContent: htmlContent,
          fileName: outputPath,
        );
      }
    } catch (e) {
      throw Exception('PDF export failed: $e');
    }
  }
}
