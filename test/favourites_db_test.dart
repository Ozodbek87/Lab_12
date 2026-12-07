import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:people_book/data/favourites_db.dart';
import 'package:people_book/models/person.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Person _samplePerson({
  required String uuid,
  required String firstName,
  required String lastName,
  String nat = 'US',
  int age = 30,
  String? idValue = 'ID-123',
}) {
  return Person(
    uuid: uuid,
    firstName: firstName,
    lastName: lastName,
    email: '${firstName.toLowerCase()}@example.com',
    phone: '555-0100',
    city: 'London',
    country: 'United Kingdom',
    postcode: 'SW1A 1AA',
    nat: nat,
    age: age,
    birthday: DateTime.utc(1996, 5, 14),
    latitude: 51.5074,
    longitude: -0.1278,
    idValue: idValue,
    thumbnail: 'https://example.com/thumb.jpg',
    picture: 'https://example.com/large.jpg',
  );
}

void main() {
  late FavouritesDb db;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await FavouritesDb.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('all() returns newest first and re-adding same person keeps count at 2', () async {
    final first = _samplePerson(uuid: 'u1', firstName: 'Alice', lastName: 'Smith');
    final second = _samplePerson(uuid: 'u2', firstName: 'Bob', lastName: 'Jones');

    await db.add(first, savedAt: 1000);
    await db.add(second, savedAt: 2000);

    final list = await db.all();
    expect(list.map((p) => p.uuid).toList(), ['u2', 'u1']);
    expect(await db.count(), 2);

    await db.add(first, savedAt: 3000);
    expect(await db.count(), 2);
    expect((await db.all()).first.uuid, 'u1');
  });

  test('remove() deletes a favourite and isFavourite() becomes false', () async {
    final person = _samplePerson(uuid: 'u1', firstName: 'Alice', lastName: 'Smith');
    await db.add(person, savedAt: 1000);
    expect(await db.isFavourite('u1'), isTrue);

    await db.remove('u1');
    expect(await db.isFavourite('u1'), isFalse);
    expect(await db.count(), 0);
  });

  test('search() handles apostrophes safely via whereArgs', () async {
    final obrien = _samplePerson(
      uuid: 'u-obrien',
      firstName: 'Conan',
      lastName: "O'Brien",
      idValue: null,
    );
    final other = _samplePerson(
      uuid: 'u-other',
      firstName: 'Ada',
      lastName: 'Lovelace',
    );
    await db.add(obrien, savedAt: 1000);
    await db.add(other, savedAt: 2000);

    final matches = await db.search("O'Brien");
    expect(matches, hasLength(1));
    expect(matches.single.uuid, 'u-obrien');
    expect(matches.single.idValue, isNull);
  });

  test('onUpgrade from v1 to v2 preserves existing rows and enables notes', () async {
    final tempDir = await Directory.systemTemp.createTemp('people_book_v1_');
    final dbPath = p.join(tempDir.path, 'migration.db');

    try {
      // Create a version 1 database without the note column
      final v1 = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (rawDb, version) => rawDb.execute('''
            CREATE TABLE favourites (
              uuid TEXT PRIMARY KEY,
              first_name TEXT NOT NULL,
              last_name TEXT NOT NULL,
              email TEXT NOT NULL,
              phone TEXT NOT NULL,
              city TEXT NOT NULL,
              country TEXT NOT NULL,
              postcode TEXT NOT NULL,
              nat TEXT NOT NULL,
              age INTEGER NOT NULL,
              birthday TEXT NOT NULL,
              latitude REAL NOT NULL,
              longitude REAL NOT NULL,
              id_value TEXT,
              thumbnail TEXT NOT NULL,
              picture TEXT NOT NULL,
              saved_at INTEGER NOT NULL
            )'''),
        ),
      );
      await v1.insert('favourites', {
        'uuid': 'legacy-1',
        'first_name': 'Grace',
        'last_name': 'Hopper',
        'email': 'grace@example.com',
        'phone': '555-0199',
        'city': 'New York',
        'country': 'United States',
        'postcode': '10001',
        'nat': 'US',
        'age': 85,
        'birthday': DateTime.utc(1906, 12, 9).toIso8601String(),
        'latitude': 40.7128,
        'longitude': -74.0060,
        'id_value': null,
        'thumbnail': 'https://example.com/t.jpg',
        'picture': 'https://example.com/l.jpg',
        'saved_at': 5000,
      });
      await v1.close();

      // Reopen via FavouritesDb (version 2)
      final migrated = await FavouritesDb.open(
        factory: databaseFactoryFfi,
        path: dbPath,
      );
      try {
        final beforeNote = await migrated.all();
        expect(beforeNote, hasLength(1));
        expect(beforeNote.single.fullName, 'Grace Hopper');
        expect(beforeNote.single.note, isNull);

        await migrated.updateNote('legacy-1', 'COBOL pioneer');
        final afterNote = await migrated.all();
        expect(afterNote.single.note, 'COBOL pioneer');
      } finally {
        await migrated.close();
      }
    } finally {
      await tempDir.delete(recursive: true);
    }
  });
}
