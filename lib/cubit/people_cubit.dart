import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/favourites_db.dart';
import '../data/people_api.dart';
import '../data/settings_store.dart';
import '../models/person.dart';

sealed class PeopleState {
  const PeopleState();
}

final class PeopleLoading extends PeopleState {
  const PeopleLoading();
}

final class PeopleError extends PeopleState {
  const PeopleError(this.message, {required this.seed});
  final String message;
  final String seed;
}

final class PeopleLoaded extends PeopleState {
  const PeopleLoaded(
    this.people, {
    required this.seed,
    required this.page,
    this.loadingMore = false,
    this.isOffline = false,
    this.offlineReason,
  });

  final List<Person> people;
  final String seed;
  final int page;
  final bool loadingMore;
  final bool isOffline;
  final String? offlineReason;
}

class PeopleCubit extends Cubit<PeopleState> {
  PeopleCubit(this._api, this._settings, {this._db})
      : super(const PeopleLoading());

  final PeopleApi _api;
  final SettingsStore _settings;
  final FavouritesDb? _db;

  Future<void> load({String? seed}) async {
    final activeSeed = seed ?? _settings.seed;
    emit(const PeopleLoading());
    try {
      final page = await _api.getPeople(
        seed: activeSeed,
        results: _settings.pageSize,
        nats: _settings.nationalities,
      );
      await _db?.saveCachedPeople(page.people);
      if (isClosed) return;
      emit(PeopleLoaded(page.people, seed: page.seed, page: page.page));
    } on ApiException catch (e) {
      final cached = await _db?.loadCachedPeople() ?? const <Person>[];
      if (isClosed) return;
      if (cached.isNotEmpty) {
        emit(
          PeopleLoaded(
            cached,
            seed: activeSeed,
            page: 1,
            isOffline: true,
            offlineReason: e.message,
          ),
        );
      } else {
        emit(PeopleError(e.message, seed: activeSeed));
      }
    }
  }

  Future<void> refresh() async {
    final newSeed = DateTime.now().millisecondsSinceEpoch.toString();
    await _settings.setSeed(newSeed);
    return load(seed: newSeed);
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! PeopleLoaded || current.loadingMore || current.isOffline) {
      return;
    }
    emit(
      PeopleLoaded(
        current.people,
        seed: current.seed,
        page: current.page,
        loadingMore: true,
      ),
    );
    try {
      final next = await _api.getPeople(
        seed: current.seed,
        page: current.page + 1,
        results: _settings.pageSize,
        nats: _settings.nationalities,
      );
      final combined = [...current.people, ...next.people];
      await _db?.saveCachedPeople(combined);
      if (isClosed) return;
      emit(PeopleLoaded(combined, seed: current.seed, page: next.page));
    } on ApiException {
      if (!isClosed) {
        emit(
          PeopleLoaded(
            current.people,
            seed: current.seed,
            page: current.page,
          ),
        );
      }
    }
  }
}
