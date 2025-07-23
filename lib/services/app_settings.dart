import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_settings.dart';

class AppSettingsService with ChangeNotifier {
  static const String _settingsKey = 'app_settings';
  AppSettings _currentSettings = AppSettings.defaultSettings();

  AppSettings get currentSettings => _currentSettings;

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_settingsKey);
      
      if (jsonString != null) {
        _currentSettings = AppSettings.fromJson(json.decode(jsonString));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading settings: $e');
      _currentSettings = AppSettings.defaultSettings();
    }
  }

  Future<void> updateSettings(AppSettings newSettings) async {
    _currentSettings = newSettings;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _settingsKey,
        json.encode(_currentSettings.toJson()),
      );
    } catch (e) {
      debugPrint('Error saving settings: $e');
    }
  }

  Future<void> resetToDefaults() async {
    await updateSettings(AppSettings.defaultSettings());
  }
}