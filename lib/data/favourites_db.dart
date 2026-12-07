import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/person.dart';

class FavouritesStats {
  const FavouritesStats({
    required this.byNationality,
    required this.averageAge,
  });

  static const empty = FavouritesStats(byNationality: {}, averageAge: null);

  final Map<String, int> byNationality;
  final double? averageAge;
}

class FavouritesDb {
  FavouritesDb(this._db);
  final Database _db;

  static const _table = 'favourites';
  static const _cacheTable = 'cached_people';
  static const _version = 2;

  static const _createCacheTableSql = '''
    CREATE TABLE IF NOT EXISTS $_cacheTable (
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
      note TEXT,
      position INTEGER NOT NULL
    )''';

  static Future<FavouritesDb> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final db = await f.openDatabase(
      path ?? join(await f.getDatabasesPath(), 'people_book.db'),
      options: OpenDatabaseOptions(
        version: _version,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_table (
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
              saved_at INTEGER NOT NULL,
              note TEXT
            )''');
          await db.execute(_createCacheTableSql);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute('ALTER TABLE $_table ADD COLUMN note TEXT');
            await db.execute(_createCacheTableSql);
          }
        },
      ),
    );
    return FavouritesDb(db);
  }

  Future<void> add(Person person, {int? savedAt}) => _db.insert(
        _table,
        {
          ...person.toMap(),
          'saved_at': savedAt ?? DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<List<Person>> all() async {
    final rows = await _db.query(_table, orderBy: 'saved_at DESC');
    return rows.map(Person.fromMap).toList();
  }

  Future<void> remove(String uuid) =>
      _db.delete(_table, where: 'uuid = ?', whereArgs: [uuid]);

  Future<bool> isFavourite(String uuid) async {
    final rows = await _db.query(
      _table,
      columns: ['uuid'],
      where: 'uuid = ?',
      whereArgs: [uuid],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> count() async {
    final result = await _db.rawQuery('SELECT COUNT(*) FROM $_table');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<Person>> search(String text) async {
    final query = text.trim();
    if (query.isEmpty) return all();
    final pattern = '%$query%';
    final rows = await _db.query(
      _table,
      where: 'first_name LIKE ? OR last_name LIKE ?',
      whereArgs: [pattern, pattern],
      orderBy: 'saved_at DESC',
    );
    return rows.map(Person.fromMap).toList();
  }

  Future<void> updateNote(String uuid, String? note) async {
    final trimmed = note?.trim();
    await _db.update(
      _table,
      {'note': (trimmed == null || trimmed.isEmpty) ? null : trimmed},
      where: 'uuid = ?',
      whereArgs: [uuid],
    );
  }

  /// Stretch Goal 2: Statistics computed directly in SQL (GROUP BY nat and AVG(age)).
  Future<FavouritesStats> stats() async {
    final natRows = await _db.rawQuery(
      'SELECT nat, COUNT(*) AS cnt FROM $_table GROUP BY nat ORDER BY cnt DESC, nat ASC',
    );
    final byNat = <String, int>{};
    for (final row in natRows) {
      byNat[row['nat'] as String] = (row['cnt'] as num).toInt();
    }

    final avgRows = await _db.rawQuery('SELECT AVG(age) AS avg_age FROM $_table');
    final rawAvg = avgRows.isNotEmpty ? avgRows.first['avg_age'] : null;
    final avgAge = rawAvg is num ? rawAvg.toDouble() : null;

    return FavouritesStats(byNationality: byNat, averageAge: avgAge);
  }

  /// Stretch Goal 1: Save last successful page into cached_people with one batch in a transaction.
  Future<void> saveCachedPeople(List<Person> people) async {
    await _db.transaction((txn) async {
      final batch = txn.batch();
      batch.delete(_cacheTable);
      for (var i = 0; i < people.length; i++) {
        batch.insert(
          _cacheTable,
          {...people[i].toMap(), 'position': i},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Person>> loadCachedPeople() async {
    final rows = await _db.query(_cacheTable, orderBy: 'position ASC');
    return rows.map(Person.fromMap).toList();
  }

  Future<void> close() => _db.close();
}
