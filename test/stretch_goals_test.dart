import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:people_book/cubit/people_cubit.dart';
import 'package:people_book/data/favourites_db.dart';
import 'package:people_book/data/people_api.dart';
import 'package:people_book/data/settings_store.dart';
import 'package:people_book/models/person.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Person _person({
  required String uuid,
  required String firstName,
  required String lastName,
  required String nat,
  required int age,
}) {
  return Person(
    uuid: uuid,
    firstName: firstName,
    lastName: lastName,
    email: '${firstName.toLowerCase()}@example.com',
    phone: '555-0100',
    city: 'Berlin',
    country: 'Germany',
    postcode: '10115',
    nat: nat,
    age: age,
    birthday: DateTime.utc(1990, 1, 1),
    latitude: 52.52,
    longitude: 13.405,
    idValue: 'ID-$uuid',
    thumbnail: 'https://example.com/t.jpg',
    picture: 'https://example.com/l.jpg',
  );
}

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('Stretch 1: offline cache stores last page in transaction and PeopleCubit falls back to it', () async {
    SharedPreferences.setMockInitialValues({'seed': 'lab12'});
    final settings = SettingsStore(await SharedPreferences.getInstance());
    final db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final fixture = File('test/fixtures/people.json').readAsStringSync();

    try {
      var failNext = false;
      final client = MockClient((_) async {
        if (failNext) throw http.ClientException('offline');
        return http.Response(
          fixture,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final cubit = PeopleCubit(PeopleApi(client: client), settings, db: db);

      await cubit.load();
      expect(cubit.state, isA<PeopleLoaded>());
      expect((cubit.state as PeopleLoaded).isOffline, isFalse);
      expect((await db.loadCachedPeople()), hasLength(3));

      failNext = true;
      await cubit.load();
      expect(cubit.state, isA<PeopleLoaded>());
      final offlineState = cubit.state as PeopleLoaded;
      expect(offlineState.isOffline, isTrue);
      expect(offlineState.people, hasLength(3));

      await cubit.close();
    } finally {
      await db.close();
    }
  });

  test('Stretch 2: SQL stats() computes GROUP BY nat and AVG(age)', () async {
    final db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    try {
      await db.add(_person(uuid: '1', firstName: 'A', lastName: 'One', nat: 'US', age: 20));
      await db.add(_person(uuid: '2', firstName: 'B', lastName: 'Two', nat: 'US', age: 40));
      await db.add(_person(uuid: '3', firstName: 'C', lastName: 'Three', nat: 'GB', age: 30));

      final stats = await db.stats();
      expect(stats.byNationality, {'US': 2, 'GB': 1});
      expect(stats.averageAge, closeTo(30.0, 0.001));
    } finally {
      await db.close();
    }
  });

  test('Stretch 3: recentSearches keeps at most 5 entries, newest first, no duplicates', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());

    for (final term in ['one', 'two', 'three', 'four', 'five', 'six']) {
      await store.addRecentSearch(term);
    }
    expect(store.recentSearches, ['six', 'five', 'four', 'three', 'two']);

    await store.addRecentSearch('Four');
    expect(store.recentSearches, ['Four', 'six', 'five', 'three', 'two']);
  });

  test('Stretch 4: exportToDummyJson sends POST JSON body and returns id', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({'id': 209, 'firstName': 'Douglas'}),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final api = PeopleApi(client: client);
    final person = _person(
      uuid: '1',
      firstName: 'Douglas',
      lastName: 'Cruz',
      nat: 'US',
      age: 51,
    );

    final id = await api.exportToDummyJson(person);
    expect(id, 209);
    expect(captured.method, 'POST');
    expect(captured.url.toString(), 'https://dummyjson.com/users/add');
    final sentBody = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(sentBody['firstName'], 'Douglas');
    expect(sentBody['lastName'], 'Cruz');
    expect(sentBody['age'], 51);
  });
}
