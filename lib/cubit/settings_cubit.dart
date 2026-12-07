import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/settings_store.dart';

@immutable
class Settings {
  const Settings({
    required this.darkMode,
    required this.pageSize,
    required this.nationalities,
    this.revision = 0,
  });

  final bool darkMode;
  final int pageSize;
  final List<String> nationalities;

  /// Incremented on reset so listeners know even if seed was the only change.
  final int revision;

  Settings copyWith({
    bool? darkMode,
    int? pageSize,
    List<String>? nationalities,
    int? revision,
  }) {
    return Settings(
      darkMode: darkMode ?? this.darkMode,
      pageSize: pageSize ?? this.pageSize,
      nationalities: nationalities ?? this.nationalities,
      revision: revision ?? this.revision,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is Settings &&
        other.darkMode == darkMode &&
        other.pageSize == pageSize &&
        other.revision == revision &&
        listEquals(other.nationalities, nationalities);
  }

  @override
  int get hashCode => Object.hash(
        darkMode,
        pageSize,
        revision,
        Object.hashAll(nationalities),
      );
}

class SettingsCubit extends Cubit<Settings> {
  SettingsCubit(this._store)
      : super(
          Settings(
            darkMode: _store.darkMode,
            pageSize: _store.pageSize,
            nationalities: _store.nationalities,
          ),
        );

  final SettingsStore _store;

  Future<void> setDarkMode(bool value) async {
    await _store.setDarkMode(value);
    if (!isClosed) emit(state.copyWith(darkMode: value));
  }

  Future<void> setPageSize(int value) async {
    await _store.setPageSize(value);
    if (!isClosed) emit(state.copyWith(pageSize: value));
  }

  Future<void> toggleNationality(String code) async {
    final normalized = code.toLowerCase();
    final updated = List<String>.from(state.nationalities);
    if (updated.contains(normalized)) {
      updated.remove(normalized);
    } else {
      updated.add(normalized);
      updated.sort();
    }
    await _store.setNationalities(updated);
    if (!isClosed) {
      emit(state.copyWith(nationalities: List<String>.unmodifiable(updated)));
    }
  }

  Future<void> reset() async {
    await _store.reset();
    if (!isClosed) {
      emit(
        Settings(
          darkMode: _store.darkMode,
          pageSize: _store.pageSize,
          nationalities: _store.nationalities,
          revision: state.revision + 1,
        ),
      );
    }
  }
}
