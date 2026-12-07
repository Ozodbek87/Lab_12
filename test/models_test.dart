import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:people_book/models/people_page.dart';
import 'package:people_book/models/person.dart';

void main() {
  test('PeoplePage.fromJson parses the saved fixture into three people', () {
    final raw = File('test/fixtures/people.json').readAsStringSync();
    final json = jsonDecode(raw) as Map<String, dynamic>;

    final page = PeoplePage.fromJson(json);

    expect(page.seed, 'lab12');
    expect(page.page, 1);
    expect(page.people, hasLength(3));

    for (final person in page.people) {
      expect(person.postcode, isA<String>());
      expect(person.postcode, isNotEmpty);
      expect(person.latitude, isA<double>());
      expect(person.longitude, isA<double>());
      expect(person.birthday, isA<DateTime>());
    }

    expect(page.people.first.fullName, 'Douglas Cruz');
    expect(page.people.first.postcode, '20672');
    expect(page.people.first.latitude, closeTo(87.3217, 0.0001));
    expect(page.people.first.longitude, closeTo(-113.9607, 0.0001));
    expect(page.people.first.idValue, '240-62-2170');
    expect(page.people.last.idValue, isNull);
  });

  test('Person.fromJson handles integer postcode and null id.value', () {
    final map = <String, dynamic>{
      'name': {'first': 'Ada', 'last': 'Lovelace'},
      'location': {
        'city': 'London',
        'country': 'United Kingdom',
        'postcode': 12345,
        'coordinates': {'latitude': '51.5074', 'longitude': '-0.1278'},
      },
      'email': 'ada@example.com',
      'login': {'uuid': 'uuid-ada-1'},
      'dob': {'date': '1815-12-10T00:00:00.000Z', 'age': 36},
      'phone': '+44 20 7946 0958',
      'id': {'name': 'NINO', 'value': null},
      'picture': {
        'large': 'https://example.com/large.jpg',
        'thumbnail': 'https://example.com/thumb.jpg',
      },
      'nat': 'GB',
    };

    final person = Person.fromJson(map);

    expect(person.uuid, 'uuid-ada-1');
    expect(person.fullName, 'Ada Lovelace');
    expect(person.postcode, '12345');
    expect(person.idValue, isNull);
    expect(person.latitude, closeTo(51.5074, 0.0001));
    expect(person.longitude, closeTo(-0.1278, 0.0001));
    expect(person.birthday, DateTime.utc(1815, 12, 10));
  });
}
