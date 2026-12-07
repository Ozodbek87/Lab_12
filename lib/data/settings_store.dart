import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class SettingsStore {
  SettingsStore(this._prefs);
  final SharedPreferences _prefs;

  static const _kDarkMode = 'dark_mode';
  static const _kPageSize = 'page_size';
  static const _kNationalities = 'nationalities';
  static const _kSeed = 'seed';
  static const _kRecentSearches = 'recent_searches';

  bool get darkMode => _prefs.getBool(_kDarkMode) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_kDarkMode, value);

  int get pageSize => _prefs.getInt(_kPageSize) ?? 20;
  Future<void> setPageSize(int value) => _prefs.setInt(_kPageSize, value);

  List<String> get nationalities =>
      List<String>.unmodifiable(_prefs.getStringList(_kNationalities) ?? const []);
  Future<void> setNationalities(List<String> value) =>
      _prefs.setStringList(_kNationalities, value);

  String get seed {
    final existing = _prefs.getString(_kSeed);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final generated = DateTime.now().millisecondsSinceEpoch.toString();
    unawaited(_prefs.setString(_kSeed, generated));
    return generated;
  }

  Future<void> setSeed(String value) => _prefs.setString(_kSeed, value);

  /// Stretch Goal 3: Last five favourites searches, newest first, no duplicates.
  List<String> get recentSearches => List<String>.unmodifiable(
        _prefs.getStringList(_kRecentSearches) ?? const [],
      );

  Future<List<String>> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return recentSearches;

    final updated = List<String>.from(recentSearches)
      ..removeWhere((item) => item.toLowerCase() == trimmed.toLowerCase())
      ..insert(0, trimmed);
    final capped = updated.length > 5 ? updated.sublist(0, 5) : updated;
    await _prefs.setStringList(_kRecentSearches, capped);
    return List<String>.unmodifiable(capped);
  }

  Future<void> clearRecentSearches() => _prefs.remove(_kRecentSearches);

  Future<void> reset() async {
    await _prefs.remove(_kDarkMode);
    await _prefs.remove(_kPageSize);
    await _prefs.remove(_kNationalities);
    await _prefs.remove(_kSeed);
  }
}
