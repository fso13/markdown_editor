import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_settings.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late ThemeMode _selectedTheme;
  late String _selectedFont;
  late double _fontSize;

  @override
  void initState() {
    super.initState();
    final settings = Provider.of<AppSettingsService>(context, listen: false);
    _selectedTheme = settings.currentSettings.themeMode;
    _selectedFont = settings.currentSettings.fontFamily;
    _fontSize = settings.currentSettings.fontSize;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final settingsService = Provider.of<AppSettingsService>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Настройки',
          style: TextStyle(color: colorScheme.onPrimary),
        ),
        backgroundColor: colorScheme.primary,
        iconTheme: IconThemeData(color: colorScheme.onPrimary),
      ),
      body: Container(
        color: colorScheme.background,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildThemeSelector(settingsService, colorScheme),
            const Divider(height: 1),
            _buildFontSelector(settingsService, colorScheme),
            const Divider(height: 1),
            _buildFontSizeSlider(settingsService, colorScheme),
            const SizedBox(height: 24),
            _buildResetButton(settingsService, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeSelector(AppSettingsService service, ColorScheme colorScheme) {
    return ListTile(
      title: Text(
        'Тема приложения',
        style: TextStyle(color: colorScheme.onBackground),
      ),
      trailing: Container(
        decoration: BoxDecoration(
          // borderRadius: BorderRadius.circular(8),
          // border: Border.all(color: colorScheme.outline),
        ),
        child: DropdownButton<ThemeMode>(
          value: _selectedTheme,
          dropdownColor: colorScheme.surface,
          underline: const SizedBox(),
          icon: Icon(Icons.arrow_drop_down, color: colorScheme.onSurface),
          style: TextStyle(color: colorScheme.onSurface),
          items: ThemeMode.values.map((mode) {
            return DropdownMenuItem(
              value: mode,
              child: Text(
                _getThemeName(mode),
                style: TextStyle(color: colorScheme.onSurface),
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedTheme = value);
              service.updateSettings(
                service.currentSettings.copyWith(themeMode: value),
              );
            }
          },
        ),
      ),
    );
  }

  String _getThemeName(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light: return 'Светлая';
      case ThemeMode.dark: return 'Тёмная';
      case ThemeMode.system: return 'Как в системе';
    }
  }

Widget _buildFontSelector(AppSettingsService service, ColorScheme colorScheme) {
  return ListTile(
    title: Text(
      'Шрифт',
      style: TextStyle(color: colorScheme.onBackground),
    ),
    trailing: Container(
      decoration: BoxDecoration(
        // borderRadius: BorderRadius.circular(8),
        // border: Border.all(color: colorScheme.outline),
      ),
      child: DropdownButton<String>(
        value: _selectedFont,
        dropdownColor: colorScheme.surface,
        underline: const SizedBox(),
        icon: Icon(Icons.arrow_drop_down, color: colorScheme.onSurface),
        style: TextStyle(color: colorScheme.onSurface),
        items: [
          DropdownMenuItem(
            value: 'Roboto',
            child: Text(
              'Roboto', 
              style: TextStyle(color: colorScheme.onSurface),
            ),
          ),
          DropdownMenuItem(
            value: 'OpenSans',
            child: Text(
              'Open Sans',
              style: TextStyle(color: colorScheme.onSurface),
            ),
          ),
          DropdownMenuItem(
            value: 'Montserrat',
            child: Text(
              'Montserrat',
              style: TextStyle(color: colorScheme.onSurface),
            ),
          ),
        ],
        onChanged: (value) {
          if (value != null) {
            setState(() => _selectedFont = value);
            service.updateSettings(
              service.currentSettings.copyWith(fontFamily: value),
            );
          }
        },
      ),
    ),
  );
}
  Widget _buildFontSizeSlider(AppSettingsService service, ColorScheme colorScheme) {
    return ListTile(
      title: Text(
        'Размер шрифта: ${_fontSize.toStringAsFixed(1)}',
        style: TextStyle(color: colorScheme.onBackground),
      ),
      subtitle: SliderTheme(
        data: SliderThemeData(
          activeTrackColor: colorScheme.primary,
          inactiveTrackColor: colorScheme.surfaceVariant,
          thumbColor: colorScheme.primary,
          overlayColor: colorScheme.primary.withOpacity(0.1),
          valueIndicatorColor: colorScheme.primary,
          activeTickMarkColor: colorScheme.onPrimary,
        ),
        child: Slider(
          min: 12.0,
          max: 24.0,
          divisions: 12,
          value: _fontSize,
          label: _fontSize.toStringAsFixed(1),
          onChanged: (value) {
            setState(() => _fontSize = value);
            service.updateSettings(
              service.currentSettings.copyWith(fontSize: value),
            );
          },
        ),
      ),
    );
  }

  Widget _buildResetButton(AppSettingsService service, ColorScheme colorScheme) {
    return ElevatedButton.icon(
      icon: Icon(
        Icons.restore,
        color: colorScheme.onPrimary,
      ),
      label: Text(
        'Сбросить настройки',
        style: TextStyle(color: colorScheme.onPrimary),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: colorScheme.primary,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      onPressed: () {
        service.resetToDefaults();
        setState(() {
          _selectedTheme = service.currentSettings.themeMode;
          _selectedFont = service.currentSettings.fontFamily;
          _fontSize = service.currentSettings.fontSize;
        });
      },
    );
  }
}