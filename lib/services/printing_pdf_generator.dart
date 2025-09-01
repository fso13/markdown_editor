import 'dart:io';
import 'dart:typed_data';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parse;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class PrintingPdfGenerator {
  static pw.Font? _regularFont;
  static pw.Font? _boldFont;
  static pw.Font? _italicFont;
  static pw.Font? _boldItalicFont;

  /// Инициализация шрифтов
  static Future<void> initializeFonts() async {
    try {
      final regularData = await rootBundle.load(
        'assets/fonts/Roboto-Regular.ttf',
      );
      final boldData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
      final italicData = await rootBundle.load(
        'assets/fonts/Roboto-Italic.ttf',
      );
      final boldItalicData = await rootBundle.load(
        'assets/fonts/Roboto-BoldItalic.ttf',
      );

      _regularFont = pw.Font.ttf(regularData);
      _boldFont = pw.Font.ttf(boldData);
      _italicFont = pw.Font.ttf(italicData);
      _boldItalicFont = pw.Font.ttf(boldItalicData);
    } catch (e) {
      print('Ошибка загрузки шрифтов: $e');
      // Используем встроенные шрифты с поддержкой Unicode
      _regularFont = pw.Font.zapfDingbats();
      _boldFont = pw.Font.zapfDingbats();
      _italicFont = pw.Font.zapfDingbats();
      _boldItalicFont = pw.Font.zapfDingbats();
    }
  }

  /// Получение стиля текста с fallback шрифтами для Unicode
  static pw.TextStyle _getTextStyle({
    required String tagName,
    Map<String, String>? attributes,
    pw.TextStyle parentStyle = const pw.TextStyle(),
  }) {
    pw.FontWeight fontWeight = parentStyle.fontWeight ?? pw.FontWeight.normal;
    pw.FontStyle fontStyle = parentStyle.fontStyle ?? pw.FontStyle.normal;
    double fontSize = parentStyle.fontSize ?? 14;
    PdfColor color = parentStyle.color ?? PdfColors.black;

    // Определяем стиль на основе тега
    switch (tagName) {
      case 'h1':
        fontSize = 24;
        fontWeight = pw.FontWeight.bold;
        color = PdfColors.blue900;
        break;
      case 'h2':
        fontSize = 20;
        fontWeight = pw.FontWeight.bold;
        color = PdfColors.blue700;
        break;
      case 'h3':
        fontSize = 18;
        fontWeight = pw.FontWeight.bold;
        break;
      case 'strong':
      case 'b':
        fontWeight = pw.FontWeight.bold;
        break;
      case 'em':
      case 'i':
        fontStyle = pw.FontStyle.italic;
        break;
      case 'small':
        fontSize = 12;
        break;
    }

    // Парсим CSS стили
    if (attributes != null && attributes.containsKey('style')) {
      final styleAttributes = _parseCss(attributes['style']!);
      if (styleAttributes.containsKey('color')) {
        color = _parseColor(styleAttributes['color']!);
      }
      if (styleAttributes.containsKey('font-size')) {
        fontSize = _parseFontSize(styleAttributes['font-size']!);
      }
      if (styleAttributes.containsKey('font-weight')) {
        fontWeight = _parseFontWeight(styleAttributes['font-weight']!);
      }
    }

    // Добавляем fallback шрифты для поддержки Unicode
    final fallbackFonts = [
      pw.Font.zapfDingbats(),
      pw.Font.courier(),
      pw.Font.helvetica(),
    ];

    return pw.TextStyle(
      font: _getFontForStyle(fontWeight: fontWeight, fontStyle: fontStyle),
      fontFallback: fallbackFonts,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: fontStyle,
      color: color,
      height: 1.5,
    );
  }

  /// Получение правильного шрифта
  static pw.Font? _getFontForStyle({
    required pw.FontWeight fontWeight,
    required pw.FontStyle fontStyle,
  }) {
    if (fontWeight == pw.FontWeight.bold && fontStyle == pw.FontStyle.italic) {
      return _boldItalicFont;
    } else if (fontWeight == pw.FontWeight.bold) {
      return _boldFont;
    } else if (fontStyle == pw.FontStyle.italic) {
      return _italicFont;
    } else {
      return _regularFont;
    }
  }

  /// Генерация PDF с правильным разбиением на страницы
  static Future<File> generatePdfFromHtml({
    required String htmlContent,
    required String fileName,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
    double margin = 20.0,
  }) async {
    if (_regularFont == null) {
      await initializeFonts();
    }

    try {
      final pdf = pw.Document();
      final htmlDocument = parse(htmlContent);

      // Используем MultiPage с правильной структурой
      pdf.addPage(
        pw.MultiPage(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.all(margin),
          theme: pw.ThemeData.withFont(
            base: _regularFont!,
            bold: _boldFont!,
            italic: _italicFont!,
            boldItalic: _boldItalicFont!,
          ),
          header: (pw.Context context) => _buildHeader(context),
          footer: (pw.Context context) => _buildFooter(context),
          build: (pw.Context context) {
            return _buildPdfContent(htmlDocument);
          },
        ),
      );

      final bytes = await pdf.save();
      final file = File(fileName);
      await file.writeAsBytes(bytes);

      return file;
    } catch (e) {
      // Если MultiPage не работает, используем альтернативный метод
      return await _generatePdfWithManualPagination(
        htmlContent: htmlContent,
        fileName: fileName,
        pageFormat: pageFormat,
        margin: margin,
      );
    }
  }

  /// Альтернативный метод с ручным разбиением на страницы
  static Future<File> _generatePdfWithManualPagination({
    required String htmlContent,
    required String fileName,
    PdfPageFormat pageFormat = PdfPageFormat.a4,
    double margin = 20.0,
  }) async {
    try {
      final pdf = pw.Document();
      final htmlDocument = parse(htmlContent);
      final allWidgets = _buildPdfContent(htmlDocument);

      // Разбиваем контент на части для каждой страницы
      final List<List<pw.Widget>> pages = [];
      List<pw.Widget> currentPage = [];
      double currentHeight = 0;
      final double maxPageHeight = pageFormat.availableHeight - (margin * 2);

      for (final widget in allWidgets) {
        final estimatedHeight = _estimateWidgetHeight(widget);

        if (currentHeight + estimatedHeight! > maxPageHeight &&
            currentPage.isNotEmpty) {
          pages.add(List.from(currentPage));
          currentPage.clear();
          currentHeight = 0;
        }

        currentPage.add(widget);
        currentHeight += estimatedHeight;
      }

      if (currentPage.isNotEmpty) {
        pages.add(currentPage);
      }

      // Добавляем каждую страницу
      for (final pageWidgets in pages) {
        pdf.addPage(
          pw.Page(
            pageFormat: pageFormat,
            margin: pw.EdgeInsets.all(margin),
            build: (pw.Context context) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: pageWidgets,
              );
            },
          ),
        );
      }

      final bytes = await pdf.save();
      final file = File(fileName);
      await file.writeAsBytes(bytes);

      return file;
    } catch (e) {
      throw Exception('Ошибка генерации PDF: $e');
    }
  }

  /// Оценка высоты виджета (упрощенная)
  static double? _estimateWidgetHeight(pw.Widget widget) {
    if (widget is pw.Text) {
      return 20;
    } else if (widget is pw.SizedBox) {
      return widget.height ?? 0;
    } else if (widget is pw.Divider) {
      return widget.height;
    }
    return 30;
  }

  /// Построение содержимого PDF
  static List<pw.Widget> _buildPdfContent(dom.Document doc) {
    final List<pw.Widget> widgets = [];

    void processNode(
      dom.Node node, {
      pw.TextStyle parentStyle = const pw.TextStyle(),
    }) {
      if (node is dom.Element) {
        final tagName = node.localName?.toLowerCase() ?? '';
        final attributes = node.attributes.map(
          (key, value) => MapEntry(key.toString(), value),
        );

        final style = _getTextStyle(
          tagName: tagName,
          attributes: attributes,
          parentStyle: parentStyle,
        );

        switch (tagName) {
          case 'h1':
            widgets.add(pw.Text(node.text, style: style));
            widgets.add(pw.SizedBox(height: 16));
            break;
          case 'h2':
            widgets.add(pw.Text(node.text, style: style));
            widgets.add(pw.SizedBox(height: 12));
            break;
          case 'h3':
            widgets.add(pw.Text(node.text, style: style));
            widgets.add(pw.SizedBox(height: 10));
            break;
          case 'p':
            widgets.add(pw.Text(node.text, style: style));
            widgets.add(pw.SizedBox(height: 8));
            break;
          case 'br':
            widgets.add(pw.SizedBox(height: 8));
            break;
          case 'hr':
            widgets.add(
              pw.Divider(height: 1, thickness: 1, color: PdfColors.grey300),
            );
            widgets.add(pw.SizedBox(height: 12));
            break;
          case 'ul':
          case 'ol':
            final items = node.querySelectorAll('li');
            for (final item in items) {
              widgets.add(
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      tagName == 'ol' ? '${items.indexOf(item) + 1}. ' : '• ',
                      style: style.copyWith(fontSize: 14),
                    ),
                    pw.Expanded(child: pw.Text(item.text, style: style)),
                  ],
                ),
              );
            }
            widgets.add(pw.SizedBox(height: 8));
            break;
          case 'div':
          case 'span':
            node.nodes.forEach(
              (child) => processNode(child, parentStyle: style),
            );
            break;
          case 'table':
            widgets.add(_buildTable(node));
            widgets.add(pw.SizedBox(height: 8));
            break;
          default:
            final text = node.text?.trim() ?? '';
            if (text.isNotEmpty) {
              widgets.add(pw.Text(text, style: style));
            }
            break;
        }
      } else if (node is dom.Text) {
        final text = node.text?.trim() ?? '';
        if (text.isNotEmpty) {
          widgets.add(pw.Text(text, style: parentStyle));
        }
      }
    }

    doc.body?.nodes.forEach((node) => processNode(node));

    return widgets;
  }

  /// Построение заголовка
  static pw.Widget _buildHeader(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 20),
      child: pw.Text(
        'Страница ${context.pageNumber}',
        style: pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
      ),
    );
  }

  /// Построение футера
  static pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 20),
      child: pw.Text(
        'Сгенерировано: ${DateTime.now().toString().split(' ')[0]}',
        style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
      ),
    );
  }

  /// Простой метод для небольших документов
  static Future<File> generateSimplePdf({
    required String htmlContent,
    required String fileName,
  }) async {
    try {
      final pdf = pw.Document();
      final htmlDocument = parse(htmlContent);
      final contentWidgets = _buildPdfContent(htmlDocument);

      // Для небольших документов используем одну страницу с Column
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.all(20),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: contentWidgets,
            );
          },
        ),
      );

      final bytes = await pdf.save();
      final file = File(fileName);
      await file.writeAsBytes(bytes);

      return file;
    } catch (e) {
      throw Exception('Ошибка генерации PDF: $e');
    }
  }

  /// Печать PDF
  static Future<void> printPdf(File pdfFile) async {
    final bytes = await pdfFile.readAsBytes();
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) => bytes,
      name: 'Документ',
    );
  }

  /// Вспомогательные методы для парсинга
  static Map<String, String> _parseCss(String css) {
    final Map<String, String> result = {};
    final properties = css.split(';');

    for (final property in properties) {
      final parts = property.split(':');
      if (parts.length == 2) {
        result[parts[0].trim()] = parts[1].trim();
      }
    }

    return result;
  }

  static PdfColor _parseColor(String colorValue) {
    try {
      if (colorValue.startsWith('#')) {
        return PdfColor.fromHex(colorValue);
      }
      return PdfColors.black;
    } catch (e) {
      return PdfColors.black;
    }
  }

  static double _parseFontSize(String fontSize) {
    try {
      if (fontSize.endsWith('px')) {
        return double.parse(fontSize.substring(0, fontSize.length - 2));
      }
      return double.parse(fontSize);
    } catch (e) {
      return 14;
    }
  }

  static pw.FontWeight _parseFontWeight(String fontWeight) {
    switch (fontWeight.toLowerCase()) {
      case 'bold':
      case '700':
      case '800':
      case '900':
        return pw.FontWeight.bold;
      default:
        return pw.FontWeight.normal;
    }
  }

  /// Построение таблицы из HTML
  static pw.Widget _buildTable(dom.Element table) {
    final rows = table.querySelectorAll('tr');
    final tableWidgets = rows.map((row) {
      final cells = row.querySelectorAll('td, th');
      return pw.TableRow(
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(width: 0.5)),
        ),
        children: cells.map((cell) {
          final isHeader = cell.localName == 'th';
          return pw.Container(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              cell.text,
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: isHeader
                    ? pw.FontWeight.bold
                    : pw.FontWeight.normal,
                color: isHeader ? PdfColors.blue800 : PdfColors.black,
              ),
            ),
          );
        }).toList(),
      );
    }).toList();

    return pw.Table(
      border: pw.TableBorder.all(width: 0.5),
      columnWidths: {
        for (int i = 0; i < (rows.first.querySelectorAll('td, th').length); i++)
          i: const pw.FlexColumnWidth(1.0),
      },
      children: tableWidgets.toList(),
    );
  }
}
