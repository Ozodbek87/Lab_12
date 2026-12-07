import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:people_book/cubit/people_cubit.dart';
import 'package:people_book/data/people_api.dart';
import 'package:people_book/data/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late String fixture;
  late SettingsStore settings;

  setUpAll(() {
    fixture = File('test/fixtures/people.json').readAsStringSync();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'seed': 'lab12'});
    settings = SettingsStore(await SharedPreferences.getInstance());
  });

  blocTest<PeopleCubit, PeopleState>(
    'load() emits [PeopleLoading, PeopleLoaded] on success',
    build: () {
      final client = MockClient(
        (_) async => http.Response(
          fixture,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      return PeopleCubit(PeopleApi(client: client), settings);
    },
    act: (cubit) => cubit.load(),
    expect: () => [
      isA<PeopleLoading>(),
      isA<PeopleLoaded>()
          .having((s) => s.people.length, 'people.length', 3)
          .having((s) => s.seed, 'seed', 'lab12')
          .having((s) => s.page, 'page', 1),
    ],
  );
}
