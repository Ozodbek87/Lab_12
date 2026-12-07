import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/favourites_db.dart';
import '../data/people_api.dart';
import '../data/settings_store.dart';
import '../models/person.dart';

sealed class FavouritesState {
  const FavouritesState();
}

final class FavouritesLoading extends FavouritesState {
  const FavouritesLoading();
}

final class FavouritesLoaded extends FavouritesState {
  const FavouritesLoaded({
    required this.people,
    required this.uuids,
    required this.totalCount,
    this.query = '',
    this.stats = FavouritesStats.empty,
    this.recentSearches = const [],
    this.exporting = false,
    this.exportMessage,
    this.exportCounter = 0,
  });

  final List<Person> people;
  final Set<String> uuids;
  final int totalCount;
  final String query;
  final FavouritesStats stats;
  final List<String> recentSearches;
  final bool exporting;
  final String? exportMessage;
  final int exportCounter;

  bool isFavourite(String uuid) => uuids.contains(uuid);

  Person? findByUuid(String uuid) {
    for (final person in people) {
      if (person.uuid == uuid) return person;
    }
    return null;
  }

  FavouritesLoaded copyWith({
    List<Person>? people,
    Set<String>? uuids,
    int? totalCount,
    String? query,
    FavouritesStats? stats,
    List<String>? recentSearches,
    bool? exporting,
    String? exportMessage,
    int? exportCounter,
  }) {
    return FavouritesLoaded(
      people: people ?? this.people,
      uuids: uuids ?? this.uuids,
      totalCount: totalCount ?? this.totalCount,
      query: query ?? this.query,
      stats: stats ?? this.stats,
      recentSearches: recentSearches ?? this.recentSearches,
      exporting: exporting ?? this.exporting,
      exportMessage: exportMessage ?? this.exportMessage,
      exportCounter: exportCounter ?? this.exportCounter,
    );
  }
}

class FavouritesCubit extends Cubit<FavouritesState> {
  FavouritesCubit(
    this._db, {
    this._settings,
    this._api,
  }) : super(const FavouritesLoading());

  final FavouritesDb _db;
  final SettingsStore? _settings;
  final PeopleApi? _api;
  String _query = '';

  Future<void> load({String? query}) async {
    if (query != null) {
      _query = query;
    }
    final allFavourites = await _db.all();
    final uuids = allFavourites.map((p) => p.uuid).toSet();
    final totalCount = await _db.count();
    final stats = await _db.stats();
    final visible =
        _query.trim().isEmpty ? allFavourites : await _db.search(_query);
    final recent = _settings?.recentSearches ?? const <String>[];
    final previous = state;
    if (isClosed) return;
    emit(
      FavouritesLoaded(
        people: visible,
        uuids: uuids,
        totalCount: totalCount,
        query: _query,
        stats: stats,
        recentSearches: recent,
        exporting: previous is FavouritesLoaded && previous.exporting,
        exportMessage: previous is FavouritesLoaded
            ? previous.exportMessage
            : null,
        exportCounter: previous is FavouritesLoaded
            ? previous.exportCounter
            : 0,
      ),
    );
  }

  Future<void> search(String query) => load(query: query);

  Future<void> submitSearch(String query) async {
    await _settings?.addRecentSearch(query);
    await load(query: query);
  }

  Future<void> clearRecentSearches() async {
    await _settings?.clearRecentSearches();
    await load();
  }

  Future<void> toggle(Person person) async {
    if (await _db.isFavourite(person.uuid)) {
      await _db.remove(person.uuid);
    } else {
      await _db.add(person);
    }
    await load();
  }

  Future<void> remove(String uuid) async {
    await _db.remove(uuid);
    await load();
  }

  Future<void> updateNote(String uuid, String? note) async {
    await _db.updateNote(uuid, note);
    await load();
  }

  /// Stretch Goal 4: Export a favourite via POST to DummyJSON through PeopleApi.
  Future<void> exportFavourite(Person person) async {
    final current = state;
    final api = _api;
    if (current is! FavouritesLoaded || api == null || current.exporting) {
      return;
    }
    emit(current.copyWith(exporting: true));
    try {
      final returnedId = await api.exportToDummyJson(person);
      if (isClosed) return;
      final latest = state;
      if (latest is FavouritesLoaded) {
        emit(
          latest.copyWith(
            exporting: false,
            exportMessage:
                'Posted ${person.fullName} to DummyJSON (returned id: $returnedId)',
            exportCounter: latest.exportCounter + 1,
          ),
        );
      }
    } on ApiException catch (e) {
      if (isClosed) return;
      final latest = state;
      if (latest is FavouritesLoaded) {
        emit(
          latest.copyWith(
            exporting: false,
            exportMessage: 'Export failed: ${e.message}',
            exportCounter: latest.exportCounter + 1,
          ),
        );
      }
    }
  }
}
