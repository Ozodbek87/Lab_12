import 'package:flutter_test/flutter_test.dart';
import 'package:people_book/data/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('empty SettingsStore returns default values and generates a seed', () async {
    final store = SettingsStore(await SharedPreferences.getInstance());

    expect(store.darkMode, isFalse);
    expect(store.pageSize, 20);
    expect(store.nationalities, isEmpty);

    final firstSeed = store.seed;
    expect(firstSeed, isNotEmpty);
    expect(store.seed, firstSeed);
  });

  test('SettingsStore persists pageSize and nationalities across instances', () async {
    final store1 = SettingsStore(await SharedPreferences.getInstance());
    await store1.setDarkMode(true);
    await store1.setPageSize(50);
    await store1.setNationalities(['us', 'gb', 'fr']);
    await store1.setSeed('custom-seed');

    final store2 = SettingsStore(await SharedPreferences.getInstance());
    expect(store2.darkMode, isTrue);
    expect(store2.pageSize, 50);
    expect(store2.nationalities, ['us', 'gb', 'fr']);
    expect(store2.seed, 'custom-seed');

    await store2.reset();
    expect(store2.darkMode, isFalse);
    expect(store2.pageSize, 20);
    expect(store2.nationalities, isEmpty);
  });
}
