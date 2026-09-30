import 'package:flutter/material.dart';
import '../config/theme.dart';
import '../models/user_settings.dart';
import '../services/local_storage_service.dart';

class SettingsProvider extends ChangeNotifier {
  final LocalStorageService _storage;
  UserSettings _settings = const UserSettings();
  List<String> _categories = ['General'];
  String _accentName = AppTheme.accentColors.keys.first;

  SettingsProvider(this._storage) {
    _loadSettings();
  }

  UserSettings get settings => _settings;
  bool get isDarkMode => _settings.isDarkMode;
  int get workDuration => _settings.workDuration;
  int get shortBreakDuration => _settings.shortBreakDuration;
  int get longBreakDuration => _settings.longBreakDuration;
  bool get autoStartBreaks => _settings.autoStartBreaks;
  bool get autoStartWork => _settings.autoStartWork;
  List<String> get categories => _categories;

  /// The chosen accent theme name (a key of [AppTheme.accentColors]). Only
  /// applied while the user is premium — see App.build.
  String get accentName => _accentName;
  Color get accentColor =>
      AppTheme.accentColors[_accentName] ?? AppTheme.primaryColor;

  void _loadSettings() {
    _settings = UserSettings(
      workDuration: _storage.getSetting('workDuration', defaultValue: 25 * 60) as int,
      shortBreakDuration: _storage.getSetting('shortBreakDuration', defaultValue: 5 * 60) as int,
      longBreakDuration: _storage.getSetting('longBreakDuration', defaultValue: 15 * 60) as int,
      autoStartBreaks: _storage.getSetting('autoStartBreaks', defaultValue: false) as bool,
      autoStartWork: _storage.getSetting('autoStartWork', defaultValue: false) as bool,
      isDarkMode: _storage.getSetting('isDarkMode', defaultValue: false) as bool,
    );
    final savedCategories = _storage.getSetting('categories') as List?;
    if (savedCategories != null && savedCategories.isNotEmpty) {
      _categories = savedCategories.cast<String>();
    }
    final savedAccent = _storage.getSetting('accentName') as String?;
    if (savedAccent != null && AppTheme.accentColors.containsKey(savedAccent)) {
      _accentName = savedAccent;
    }
    notifyListeners();
  }

  Future<void> setAccent(String name) async {
    if (!AppTheme.accentColors.containsKey(name)) return;
    _accentName = name;
    await _storage.saveSetting('accentName', name);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _settings = _settings.copyWith(isDarkMode: value);
    await _storage.saveSetting('isDarkMode', value);
    notifyListeners();
  }

  Future<void> setWorkDuration(int seconds) async {
    _settings = _settings.copyWith(workDuration: seconds);
    await _storage.saveSetting('workDuration', seconds);
    notifyListeners();
  }

  Future<void> setShortBreakDuration(int seconds) async {
    _settings = _settings.copyWith(shortBreakDuration: seconds);
    await _storage.saveSetting('shortBreakDuration', seconds);
    notifyListeners();
  }

  Future<void> setLongBreakDuration(int seconds) async {
    _settings = _settings.copyWith(longBreakDuration: seconds);
    await _storage.saveSetting('longBreakDuration', seconds);
    notifyListeners();
  }

  Future<void> setAutoStartBreaks(bool value) async {
    _settings = _settings.copyWith(autoStartBreaks: value);
    await _storage.saveSetting('autoStartBreaks', value);
    notifyListeners();
  }

  Future<void> setAutoStartWork(bool value) async {
    _settings = _settings.copyWith(autoStartWork: value);
    await _storage.saveSetting('autoStartWork', value);
    notifyListeners();
  }

  Future<void> addCategory(String category) async {
    if (!_categories.contains(category)) {
      _categories.add(category);
      await _storage.saveSetting('categories', _categories);
      notifyListeners();
    }
  }

  Future<void> removeCategory(String category) async {
    if (category != 'General') {
      _categories.remove(category);
      await _storage.saveSetting('categories', _categories);
      notifyListeners();
    }
  }
}
