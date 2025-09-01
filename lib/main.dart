import 'package:flutter/material.dart';
import 'package:markdown_editor/markdown_theme.dart';
import 'package:markdown_editor/services/file_service.dart';
import 'package:markdown_editor/services/project_service.dart';
import 'package:provider/provider.dart';
import 'models/app_settings.dart';
import 'services/app_settings.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settingsService = AppSettingsService();
  final projectService = ProjectService();
  final fileService = FileService();

  await settingsService.loadSettings();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsService),
        Provider.value(value: projectService),
        Provider.value(value: fileService), // Добавляем FileService
      ],
      child: const MarkdownEditorApp(),
    ),
  );
}

class MarkdownEditorApp extends StatelessWidget {
  const MarkdownEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<AppSettingsService>(context).currentSettings;

    return MaterialApp(
      title: 'Markdown Editor',
      theme: ThemeData.light().copyWith(
        textTheme: TextTheme(
          bodyMedium: TextStyle(
            fontFamily: settings.fontFamily,
            fontSize: settings.fontSize,
          ),
        ),
      ),
      darkTheme: ThemeData.dark().copyWith(
        textTheme: TextTheme(
          bodyMedium: TextStyle(
            fontFamily: settings.fontFamily,
            fontSize: settings.fontSize,
          ),
        ),
      ),
      themeMode: settings.themeMode,
      home: const HomeScreen(),
    );
  }

  // Метод для построения темы
  ThemeData _buildTheme(Brightness brightness, AppSettings settings) {
    final isDark = brightness == Brightness.dark;
    final primaryColor = Colors.deepPurple;
    final backgroundColor = isDark
        ? const Color(0xFF121212)
        : const Color(0xFFF5F5F5);

    // Цвета текста
    final textColor = isDark ? Colors.white : Colors.black87;
    final secondaryTextColor = isDark ? Colors.white70 : Colors.black54;

    // Цветовая схема
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primaryColor,
      onPrimary: Colors.white,
      secondary: primaryColor.withAlpha((255.0 * 0.8).round()),
      onSecondary: Colors.white,
      error: Colors.red[400]!,
      onError: Colors.white,
      surface: backgroundColor,
      onSurface: textColor,
      outline: primaryColor.withAlpha((255.0 * 0.3).round()),
    );

    // Базовая тема
    final baseTheme = ThemeData(
      colorScheme: colorScheme,
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: backgroundColor,
      cardColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      dividerColor: primaryColor.withAlpha((255.0 * 0.2).round()),
    );

    // Расширенная тема с кастомизацией
    return baseTheme.copyWith(
dialogTheme: DialogThemeData(
      backgroundColor: isDark
          ? primaryColor.withAlpha((255.0 * 0.2).round())
          : primaryColor,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      titleTextStyle: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.black,
      ),
      contentTextStyle: TextStyle(
        fontSize: 16,
        color: Colors.grey[800],
      ),
    ),
 
      textTheme: _buildTextTheme(
        baseTheme.textTheme,
        textColor,
        secondaryTextColor,
      ),
      primaryTextTheme: _buildTextTheme(
        baseTheme.primaryTextTheme,
        Colors.white,
      ),
      appBarTheme: _buildAppBarTheme(primaryColor, isDark),
      cardTheme: _buildCardTheme(isDark, primaryColor),
      elevatedButtonTheme: _buildElevatedButtonTheme(primaryColor),
      textButtonTheme: _buildTextButtonTheme(primaryColor),
      outlinedButtonTheme: _buildOutlinedButtonTheme(primaryColor),
      inputDecorationTheme: _buildInputDecorationTheme(isDark, primaryColor),
      checkboxTheme: _buildCheckboxTheme(primaryColor),
      radioTheme: _buildRadioTheme(primaryColor),
      switchTheme: _buildSwitchTheme(primaryColor, isDark),
      chipTheme: _buildChipTheme(primaryColor, isDark),
      dividerTheme: _buildDividerTheme(primaryColor),
      listTileTheme: _buildListTileTheme(primaryColor, isDark),

      extensions: <ThemeExtension<dynamic>>[
        MarkdownTheme(
          heading1: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
          heading2: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
          heading3: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
          paragraph: TextStyle(fontSize: 16, color: textColor, height: 1.5),
          blockquote: TextStyle(
            fontSize: 16,
            color: secondaryTextColor,
            fontStyle: FontStyle.italic,
          ),
          code: TextStyle(
            fontFamily: 'monospace',
            fontSize: 14,
            backgroundColor: isDark ? Colors.grey[800]! : Colors.grey[200]!,
            color: isDark ? Colors.lightGreenAccent : Colors.green[800]!,
          ),
          link: TextStyle(
            color: primaryColor,
            decoration: TextDecoration.underline,
          ),
          divider: DividerThemeData(
            color: primaryColor.withAlpha((255.0 * 0.2).round()),
            thickness: 1,
            space: 16,
          ),
        ),
      ],
    );
  }

  // Вспомогательные методы для построения компонентов темы
  TextTheme _buildTextTheme(
    TextTheme base,
    Color primaryColor, [
    Color? secondaryColor,
  ]) {
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        color: primaryColor,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: base.bodyLarge?.copyWith(color: primaryColor, height: 1.5),
      bodyMedium: base.bodyMedium?.copyWith(
        color: secondaryColor ?? primaryColor.withAlpha((255.0 * 0.8).round()),
      ),
      labelLarge: base.labelLarge?.copyWith(color: primaryColor),
    );
  }

  AppBarTheme _buildAppBarTheme(Color primaryColor, bool isDark) {
    return AppBarTheme(
      backgroundColor: isDark
          ? primaryColor.withAlpha((255.0 * 0.2).round())
          : primaryColor,
      elevation: 0,
      centerTitle: true,
      iconTheme: const IconThemeData(color: Colors.white),
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  CardThemeData _buildCardTheme(bool isDark, Color primaryColor) {
    return CardThemeData(
      elevation: 1,
      margin: const EdgeInsets.all(8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: isDark
          ? primaryColor.withAlpha((255.0 * 0.1).round())
          : Colors.white,
    );
  }

  ElevatedButtonThemeData _buildElevatedButtonTheme(Color primaryColor) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  TextButtonThemeData _buildTextButtonTheme(Color primaryColor) {
    return TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  OutlinedButtonThemeData _buildOutlinedButtonTheme(Color primaryColor) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryColor,
        side: BorderSide(color: primaryColor.withAlpha((255.0 * 0.5).round())),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }

  InputDecorationTheme _buildInputDecorationTheme(
    bool isDark,
    Color primaryColor,
  ) {
    return InputDecorationTheme(
      filled: true,
      fillColor: isDark
          ? Colors.white.withAlpha((255.0 * 0.05).round())
          : Colors.black.withAlpha((255.0 * 0.03).round()),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(
          color: primaryColor.withAlpha((255.0 * 0.2).round()),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
    );
  }

  CheckboxThemeData _buildCheckboxTheme(Color primaryColor) {
    return CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) {
          return primaryColor;
        }
        return Colors.transparent;
      }),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      side: BorderSide(
        color: primaryColor.withAlpha((255.0 * 0.6).round()),
        width: 1.5,
      ),
    );
  }

  RadioThemeData _buildRadioTheme(Color primaryColor) {
    return RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) {
          return primaryColor;
        }
        return Colors.transparent;
      }),
    );
  }

  SwitchThemeData _buildSwitchTheme(Color primaryColor, bool isDark) {
    return SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) {
          return primaryColor;
        }
        return isDark ? Colors.grey : Colors.grey[300]!;
      }),
      trackColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.selected)) {
          return primaryColor.withAlpha((255.0 * 0.5).round());
        }
        return isDark ? Colors.grey[700]! : Colors.grey[400]!;
      }),
    );
  }

  ChipThemeData _buildChipTheme(Color primaryColor, bool isDark) {
    return ChipThemeData(
      backgroundColor: primaryColor.withAlpha(
        (255.0 * (isDark ? 0.15 : 0.1)).round(),
      ),
      labelStyle: TextStyle(
        color: isDark ? Colors.white : primaryColor,
        fontWeight: FontWeight.w500,
      ),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
  }

  DividerThemeData _buildDividerTheme(Color primaryColor) {
    return DividerThemeData(
      color: primaryColor.withAlpha((255.0 * 0.2).round()),
      thickness: 1,
      space: 16,
    );
  }

  ListTileThemeData _buildListTileTheme(Color primaryColor, bool isDark) {
    return ListTileThemeData(
      tileColor: isDark
          ? primaryColor.withAlpha((255.0 * 0.08).round())
          : primaryColor.withAlpha((255.0 * 0.04).round()),
      iconColor: isDark
          ? primaryColor.withAlpha((255.0 * 0.8).round())
          : primaryColor.withAlpha((255.0 * 0.7).round()),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      titleTextStyle: TextStyle(
        fontWeight: FontWeight.w500,
        color: isDark ? Colors.white : Colors.black87,
      ),
      subtitleTextStyle: TextStyle(
        color: isDark ? Colors.white70 : Colors.black54,
      ),
    );
  }
}
