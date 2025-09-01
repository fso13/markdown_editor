import 'dart:io';
import 'package:htmltopdfwidgets/htmltopdfwidgets.dart';
import 'package:markdown_editor/services/printing_pdf_generator.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:path/path.dart' as p;

class PdfExportService {
  static Future<void> exportMarkdownToPdf(String inputPath) async {
    try {
      // 1. Загрузка шрифта с поддержкой кириллицы
      final fontData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      final ttf = pw.Font.ttf(fontData);

      final boldFontData = await rootBundle.load(
        'assets/fonts/Roboto-Bold.ttf',
      );
      final boldTtf = pw.Font.ttf(boldFontData);

      final italicFontData = await rootBundle.load(
        'assets/fonts/Roboto-Italic.ttf',
      );
      final italicTtf = pw.Font.ttf(italicFontData);
      // 2. Чтение Markdown файла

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

        PrintingPdfGenerator.generatePdfFromHtml(htmlContent: htmlContent, fileName: outputPath);
        // final pdf = pw.Document();
        // final widgets = await HTMLToPdf().convertMarkdown(markdownContent, fontFallback: [ttf,italicTtf,boldTtf]);
        // pdf.addPage(pw.MultiPage(build: (context) => widgets));
        // File(outputPath).writeAsBytes(await pdf.save());
      }
    } catch (e) {
      throw Exception('PDF export failed: $e');
    }
  }

}
