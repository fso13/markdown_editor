import 'package:flutter/material.dart';

class AppSettings {
  final ThemeMode themeMode;
  final String fontFamily;
  final double fontSize;
  final bool autoSave;
  final List<String> recentProjects;

  const AppSettings({
    required this.themeMode,
    required this.fontFamily,
    required this.fontSize,
    required this.autoSave,
    required this.recentProjects,
  });

  factory AppSettings.defaultSettings() {
    return const AppSettings(
      themeMode: ThemeMode.system,
      fontFamily: 'Roboto',
      fontSize: 14.0,
      autoSave: true,
      recentProjects: [],
    );
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      themeMode: _parseThemeMode(json['themeMode']),
      fontFamily: json['fontFamily'] ?? 'Roboto',
      fontSize: (json['fontSize'] ?? 14.0).toDouble(),
      autoSave: json['autoSave'] ?? true,
      recentProjects: List<String>.from(json['recentProjects'] ?? []),
    );
  }

  static ThemeMode _parseThemeMode(String value) {
    try {
      return ThemeMode.values.firstWhere(
        (e) => e.toString() == value,
        orElse: () => ThemeMode.system,
      );
    } catch (e) {
      return ThemeMode.system;
    }
  }

  Map<String, dynamic> toJson() => {
    'themeMode': themeMode.toString(),
    'fontFamily': fontFamily,
    'fontSize': fontSize,
    'autoSave': autoSave,
    'recentProjects': recentProjects,
  };

  AppSettings copyWith({
    ThemeMode? themeMode,
    String? fontFamily,
    double? fontSize,
    bool? autoSave,
    List<String>? recentProjects,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      autoSave: autoSave ?? this.autoSave,
      recentProjects: recentProjects ?? this.recentProjects,
    );
  }
}