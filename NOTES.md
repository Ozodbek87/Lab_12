# People Book — Lab Notes

## Part 1: Setup and First Request

1. **Run `peek.dart` twice. Are the three people the same? Remove `seed` and run it twice more. What changed, and why does a seed matter for paging and for tests?**
   - With `seed=lab12`, both runs return the exact same three people (`Douglas Cruz`, `Ibralina da Mata`, `ایلیا قاسمی`) and the same `info` (`{seed: lab12, results: 3, page: 1, version: 1.4}`).
   - Without `seed`, each request returns a completely different set of random people, and the server generates a new random hex seed in `info.seed` every time.
   - **Why a seed matters:** For **paging**, passing the same `seed` with `page=1`, `page=2`, etc. makes the API return deterministic, non-overlapping slices of one sequence; without a seed, `page=2` would just be a fresh random list with possible duplicates. For **tests** (and debugging), a fixed seed makes responses repeatable and predictable.

2. **In `people.json`, find an object nested two levels deep, a number that is sent as a string, and a value you could use as a unique id for a person.**
   - **Object nested two levels deep (inside each person in `results`):** `location.street` (`{"number": 3167, "name": "W 6th St"}`), `location.coordinates` (`{"latitude": "87.3217", "longitude": "-113.9607"}`), or `location.timezone` (`{"offset": "+10:00", "description": "..."}`).
   - **Number sent as a string:** `location.coordinates.latitude` (`"87.3217"`) and `location.coordinates.longitude` (`"-113.9607"`). (For some nationalities like GB/NL, `location.postcode` is also a string.)
   - **Unique id:** `login.uuid` (e.g., `"42f5dc11-3943-49d6-8f79-581949b5c22f"`). Unlike `id.value`, which is `null` for some nationalities (such as `IR` in our fixture), `login.uuid` is always present and unique per generated user.

3. **Request `results=20` with `nat=us,gb,nl` and print the `runtimeType` of every `postcode`. Which types do you see?**
   - Both `int` (for US numeric postcodes such as `34206`) and `String` (for GB/NL alphanumeric postcodes such as `"K9 7RY"` or `"1234 AB"`). Casting with `as String` or `as int` will eventually throw a `TypeError`; using `.toString()` safely handles both.

4. **Add `gender=female` to the seeded request. Is the filter respected together with a seed? Record what you saw.**
   - **No.** Requesting `results=3&seed=lab12&gender=female` still returned the exact same seeded users: Douglas (`male`), Ibralina (`female`), and ایلیا (`male`). On `randomuser.me`, providing a `seed` overrides/ignores the `gender` parameter.

5. **Look at `info`. There is no `total`. What does that mean for a Load more button?**
   - Because `randomuser.me` generates synthetic users on demand, there is no finite total count in `info`. Therefore, the app cannot display "X of Y" or disable "Load more" at a known final page; the **Load more** button remains available indefinitely and displays how many people are currently loaded (e.g. `Load more (20 shown)`).

## Part 2: Models and the API Service

1. **`coordinates.latitude` arrives as `"-69.8246"`. What happens with `as double`? What is the right call?**
   - Using `as double` throws a runtime `TypeError` (`type 'String' is not a subtype of type 'double' in type cast`) because JSON carries the coordinate as a `String`, not a JSON number.
   - The right call is `double.parse(coordinates['latitude'].toString())` (or `double.parse(coordinates['latitude'] as String)`), which converts the string representation into a `double`.

2. **The response also contains `login.password` and its hashes. Your model ignores them. Why is ignoring every key you do not need the right default?**
   - **Smaller surface area & resilience:** If the API renames, removes, or changes the type of unused fields, your model won't break.
   - **Security & privacy:** Never parsing, holding in memory, or accidentally persisting sensitive fields (like passwords and hashes) avoids unnecessary exposure.
   - **Simplicity:** Less code to maintain, smaller objects in memory, and cleaner database schemas.

## Part 3: A Cubit for the People List

1. **Retry keeps the seed and pull to refresh changes it. Why is that the right behaviour for each?**
   - **Retry** happens after a failed request (e.g., temporary network drop). The user still wanted the list they were trying to load, so keeping the same `seed` attempts to fetch that exact same list once connectivity recovers.
   - **Pull to refresh** is an explicit request for *fresh* people. Because `randomuser.me` always returns identical people for the same seed, generating a new seed is the only way to actually fetch a new set of people.

2. **Lab 11 needed a second request for details and this lab does not. What in the two APIs explains the difference?**
   - In Lab 11, the list endpoint returned summary objects (or required fetching `/item/:id` for full details) and supported looking up a single resource by ID.
   - `randomuser.me` is a read-only random generator with no `/users/:id` endpoint, and its list response (`results`) already includes every field for each person (`name`, `location`, `email`, `dob`, `phone`, `picture`, `id`, `nat`). Passing the `Person` directly to the details screen avoids an impossible or redundant network call.

## Part 4: Settings with `shared_preferences`

1. **Sort these into belongs in `shared_preferences` or does not, with one reason each: the theme, a login token, 500 favourite people, the last seed.**
   - **The theme** — *Belongs in `shared_preferences`*: a single boolean (`dark_mode`) that needs instant read before `runApp` so the first frame uses the right theme.
   - **A login token** — *Does NOT belong in `shared_preferences`*: `shared_preferences` is stored in plain text without encryption; sensitive secrets/tokens belong in secure storage (e.g., `flutter_secure_storage` / Android Keystore / iOS Keychain).
   - **500 favourite people** — *Does NOT belong in `shared_preferences`*: structured collections that must be queried, filtered, sorted, updated, and counted belong in a relational database like SQLite, not a flat key-value XML/plist file loaded entirely into memory.
   - **The last seed** — *Belongs in `shared_preferences`*: a tiny single string (`seed`) remembered across restarts so the app re-opens the same paged list.

2. **Misspell the key in one getter only. Does the compiler complain? What does the user see?**
   - **Does the compiler complain?** No — keys are plain `String` literals, so a typo like `'page_siz'` is valid Dart syntax and compiles without any error or warning.
   - **What does the user see?** The setter writes to `'page_size'`, while the misspelled getter reads `'page_siz'` which is always `null` and falls back to the default (`20`). Every time the user changes the setting and restarts the app, their choice appears to vanish and reset to `20`.

3. **With Device Explorer in Android Studio, find the file where your values are stored. What format is it, and what do your keys look like inside?**
   - On Android, `shared_preferences` stores values at `/data/data/com.example.people_book/shared_prefs/FlutterSharedPreferences.xml`.
   - **Format:** Plain XML (`<map>` containing `<boolean>`, `<long>`, `<string>` elements).
   - **Key names inside:** The Flutter `shared_preferences` plugin prefixes every key with `flutter.` — e.g., `flutter.dark_mode`, `flutter.page_size`, `flutter.nationalities`, and `flutter.seed` (and string lists are serialized with a base64/JSON prefix `VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu`).

4. **Uninstall the app and install it again. What happened to the settings?**
   - All saved settings were **deleted** (the app returned to defaults: light theme, 20 per page, all nationalities, and a newly generated seed). Uninstalling an app deletes its private app data directory (`/data/data/<package>/`), including `shared_prefs` and SQLite databases (assuming Android Auto Backup is not restoring it).

## Part 5: Favourites in SQLite

- **SQLite column type choices (T16):**
  - `birthday`: **`TEXT NOT NULL`** stored as an ISO-8601 UTC string (`birthday.toIso8601String()`). ISO-8601 strings are human-readable in App Inspection, avoid timezone/epoch ambiguity for dates before 1970 (such as people born in 1959), and still sort chronologically.
  - `latitude` and `longitude`: **`REAL NOT NULL`** (SQLite floating-point numbers).
  - `id_value`: **`TEXT`** (nullable, because some nationalities send `null`).
  - `note`: **`TEXT`** (nullable, added in database version 2 via `onUpgrade`).

1. **Write `search` once with the text interpolated into the SQL string and search for `O'Brien`. What happens, and what does `whereArgs` do differently?**
   - If you interpolate into SQL (`"first_name LIKE '%$text%'"`), searching for `O'Brien` produces `first_name LIKE '%O'Brien%'`. The apostrophe prematurely closes the SQL string literal, causing a **`DatabaseException` syntax error** (`near "Brien": syntax error`), and leaves the query vulnerable to **SQL injection**.
   - Passing `'first_name LIKE ? OR last_name LIKE ?'` with `whereArgs: ['%$query%', '%$query%']` sends the SQL structure and the data separately via parameterized prepared statements. SQLite treats the entire argument strictly as literal data, so quotes and special characters never alter the SQL syntax.

2. **After T16, the app on a phone that already had the database fails with `no such column`. Why? Name two ways to fix it and say which one is acceptable for an app that real users have installed.**
   - **Why:** `onCreate` only runs when the `.db` file does not exist yet. Editing the `CREATE TABLE` statement in Dart does not alter an existing database file on disk, so inserting or querying the new columns throws `no such column`.
   - **Two ways to fix it:**
     1. Uninstall/clear the app data so `onCreate` runs fresh on an empty file.
     2. Increment the database `version` and run `ALTER TABLE` migration statements inside `onUpgrade`.
   - **Which is acceptable for real users:** Incrementing `version` and migrating in **`onUpgrade`**. Reinstalling or wiping the database destroys all saved user data.

3. **Why does the table store the whole person and not only the `uuid`?**
   - `randomuser.me` is a read-only stateless generator with **no endpoint to look up a person by `uuid`** (and it does not persist user accounts). Furthermore, the favourites screen must work completely **offline** (in airplane mode). Storing every column of the person locally guarantees offline display without any network dependency.

4. **Open the database with App Inspection in Android Studio and run `SELECT nat, COUNT(*) FROM favourites GROUP BY nat`. Paste the result.**
   - Running `SELECT nat, COUNT(*) FROM favourites GROUP BY nat` against the `favourites` table (for example, with the three people from `seed=lab12` favourited: Douglas Cruz (`US`), Ibralina da Mata (`BR`), and ایلیا قاسمی (`IR`)) produces:

     | nat | COUNT(*) |
     | --- | -------- |
     | BR  | 1        |
     | IR  | 1        |
     | US  | 1        |

   *(Verified identically via SQLite in unit tests and surfaced live on the Favourites screen in Stretch Goal 2.)*

---

## Checkpoint Questions

### 1. Trace one person from the HTTP response to a favourites row, and back onto the screen after a restart with no network.
1. **Network response (`String` / UTF-8 bytes) → `Map<String, dynamic>`:** In [`lib/data/people_api.dart`](lib/data/people_api.dart), `PeopleApi._get` receives an `http.Response`, decodes `response.bodyBytes` as UTF-8, and parses it with `jsonDecode` into a `Map<String, dynamic>`.
2. **`Map<String, dynamic>` → `PeoplePage` → `Person`:** In [`lib/models/people_page.dart`](lib/models/people_page.dart), `PeoplePage.fromJson` extracts `results` (`List<dynamic>`) and maps each nested `Map<String, dynamic>` through `Person.fromJson` in [`lib/models/person.dart`](lib/models/person.dart) into a flat `Person` instance.
3. **`Person` → `PeopleState` (`PeopleLoaded`) → UI:** In [`lib/cubit/people_cubit.dart`](lib/cubit/people_cubit.dart), `PeopleCubit.load` emits `PeopleLoaded(people, ...)`, which `PeopleScreen` ([`lib/screens/people_screen.dart`](lib/screens/people_screen.dart)) renders via `PersonTile` ([`lib/widgets/person_tile.dart`](lib/widgets/person_tile.dart)).
4. **`Person` → `Map<String, Object?>` (SQLite row):** When the user taps the star button, `FavouritesCubit.toggle` ([`lib/cubit/favourites_cubit.dart`](lib/cubit/favourites_cubit.dart)) calls `FavouritesDb.add` ([`lib/data/favourites_db.dart`](lib/data/favourites_db.dart)), which converts the `Person` using `person.toMap()` (`Map<String, Object?>`), adds `saved_at`, and inserts a row into the `favourites` table in `people_book.db`.
5. **Cold restart with no network (`SQLite row` → `Map<String, Object?>` → `Person` → `FavouritesState` → UI):**
   - `main()` ([`lib/main.dart`](lib/main.dart)) opens `people_book.db` with `FavouritesDb.open()` and creates `FavouritesCubit(db)..load()`.
   - `FavouritesDb.all()` queries the `favourites` table and receives `List<Map<String, Object?>>` rows from SQLite.
   - Each row is converted back into a `Person` via `Person.fromMap(row)` ([`lib/models/person.dart`](lib/models/person.dart)).
   - `FavouritesCubit` emits `FavouritesLoaded(people: ..., uuids: ..., totalCount: ...)` ([`lib/cubit/favourites_cubit.dart`](lib/cubit/favourites_cubit.dart)).
   - `FavouritesScreen` ([`lib/screens/favourites_screen.dart`](lib/screens/favourites_screen.dart)) draws the `Person` list through `PersonTile` without making any network call (and failed avatar images fall back to an icon via `errorBuilder`).

### 2. The app uses three places for data: the network, `shared_preferences`, and SQLite. For each, name one thing this app keeps there and one reason it does not belong in the other two.
- **Network (`randomuser.me`):** Keeps the **generated directory of fresh people**. It does not belong in `shared_preferences` (far too large and structured for flat key-value preferences) and does not belong solely in SQLite (the directory is effectively infinite and freshly generated on demand by the server).
- **`shared_preferences`:** Keeps **small user preferences such as `dark_mode`, `page_size`, `nationalities`, and `seed`**. They do not belong on the network (`randomuser.me` is read-only and has no user accounts, and the theme must be available synchronously before the first frame offline) and do not need SQLite (creating tables, schemas, and migrations for four scalar settings adds unnecessary complexity).
- **SQLite (`people_book.db`):** Keeps **saved favourite people (with their personal notes)**. They do not belong on the network (`randomuser.me` cannot store data and favourites must work offline in airplane mode) and do not belong in `shared_preferences` (structured multi-column records need `ORDER BY`, `LIKE` search, `COUNT(*)`, `GROUP BY`, `UPDATE`, and `DELETE` queries rather than loading and rewriting one giant blob).

### 3. What do `seed` and `page` do together, and why does the app save the seed?
- Together, `seed` fixes the pseudo-random generator sequence on `randomuser.me`, and `page` selects a specific slice (`page=1`, `page=2`, ...) of that deterministic sequence. Using the same `seed` ensures page 2 genuinely continues page 1 without random duplicates.
- The app saves the `seed` in `shared_preferences` so that after closing and reopening the app, the user gets the **same list of people** they were browsing instead of a completely different random set every launch—until they explicitly pull to refresh (which generates and saves a new seed).

### 4. When does `onCreate` run and when does `onUpgrade` run? What does a user lose if your fix for a schema change is to reinstall the app?
- **`onCreate`** runs **only once**, when the SQLite database file does not exist yet on the device (e.g., first install).
- **`onUpgrade`** runs when the database file already exists on disk and the `version` number passed to `openDatabase` is **higher** than the `user_version` stored inside the existing database file.
- If your fix for a schema change is to uninstall/reinstall the app, the user loses **all locally stored data**: every saved favourite, every personal note, cached offline people, and all their saved settings (`dark_mode`, `page_size`, `nationalities`, `seed`).

### 5. Why must every value in a query go through `?`, and why are preference keys constants? Give the bug each rule prevents.
- **SQL values via `?` (`whereArgs`):** Parameterized queries keep SQL code separate from data values. This prevents **syntax crashes** on inputs containing quotes (like searching for `O'Brien`) and **SQL injection** attacks where crafted input alters the SQL statement.
- **Preference keys as `static const` constants:** Both getters and setters reference the exact same compile-time constant string. This prevents **silent key-mismatch typos** (where a setter writes `'page_size'` and a getter reads `'page_siz'`, which compiles without error but silently returns `null`/default and makes saved settings appear to vanish).

---

## Stretch Goals

1. **Offline copy of the list (`cached_people`):**
   - `FavouritesDb.saveCachedPeople` replaces the `cached_people` table inside a single `_db.transaction` using one `txn.batch()` (`batch.delete` + `batch.insert` for every person with its `position`).
   - When `PeopleCubit.load()` fails with an `ApiException`, it reads `loadCachedPeople()`. If cached people exist, it emits `PeopleLoaded(..., isOffline: true)`, and `PeopleScreen` displays an offline banner with a Retry button.

2. **Statistics (computed in SQL, not Dart):**
   - `FavouritesDb.stats()` runs `SELECT nat, COUNT(*) AS cnt FROM favourites GROUP BY nat ORDER BY cnt DESC, nat ASC` and `SELECT AVG(age) AS avg_age FROM favourites`.
   - `FavouritesScreen` displays the SQL-computed average age and per-nationality counts whenever at least one favourite is saved.

3. **Recent searches (`shared_preferences`):**
   - `SettingsStore.addRecentSearch` maintains up to 5 searches under `'recent_searches'` (`List<String>`), newest first, removing case-insensitive duplicates.
   - `FavouritesScreen` displays them as `ActionChip`s; tapping a chip restores the query and runs the search again.

4. **POST request to `https://dummyjson.com/users/add`:**
   - `PeopleApi.exportToDummyJson` sends a favourite's details as a JSON `POST` body to `https://dummyjson.com/users/add` and returns the integer `id` from the JSON response (e.g., `209`), invoked via `FavouritesCubit.exportFavourite` from `PersonDetailsScreen`.
   - **Why that person cannot be fetched afterwards:** DummyJSON is a mock/fake REST API for testing. Its `/users/add` endpoint **simulates** a successful `POST` creation by echoing the payload with a synthetic next `id` (such as `209`), but it does **not** actually persist the new record to the server's database. A subsequent `GET https://dummyjson.com/users/209` therefore returns HTTP `404` (`User with id '209' not found`).
