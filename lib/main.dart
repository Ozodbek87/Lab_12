import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cubit/favourites_cubit.dart';
import 'cubit/people_cubit.dart';
import 'cubit/settings_cubit.dart';
import 'data/favourites_db.dart';
import 'data/people_api.dart';
import 'data/settings_store.dart';
import 'screens/people_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final favouritesDb = await FavouritesDb.open();
  runApp(
    PeopleBookApp(
      settings: SettingsStore(prefs),
      favouritesDb: favouritesDb,
    ),
  );
}

class PeopleBookApp extends StatelessWidget {
  const PeopleBookApp({
    super.key,
    required this.settings,
    required this.favouritesDb,
  });

  final SettingsStore settings;
  final FavouritesDb favouritesDb;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: settings),
        RepositoryProvider.value(value: favouritesDb),
        RepositoryProvider(create: (_) => PeopleApi()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (context) => SettingsCubit(context.read<SettingsStore>()),
          ),
          BlocProvider(
            create: (context) => PeopleCubit(
              context.read<PeopleApi>(),
              context.read<SettingsStore>(),
              db: context.read<FavouritesDb>(),
            )..load(),
          ),
          BlocProvider(
            create: (context) => FavouritesCubit(
              context.read<FavouritesDb>(),
              settings: context.read<SettingsStore>(),
              api: context.read<PeopleApi>(),
            )..load(),
          ),
        ],
        child: BlocListener<SettingsCubit, Settings>(
          listenWhen: (previous, current) =>
              previous.pageSize != current.pageSize ||
              previous.revision != current.revision ||
              !listEquals(previous.nationalities, current.nationalities),
          listener: (context, _) {
            context.read<PeopleCubit>().load();
          },
          child: BlocBuilder<SettingsCubit, Settings>(
            builder: (context, settingsState) {
              return MaterialApp(
                title: 'People Book',
                themeMode:
                    settingsState.darkMode ? ThemeMode.dark : ThemeMode.light,
                theme: ThemeData(
                  colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
                  useMaterial3: true,
                ),
                darkTheme: ThemeData(
                  colorScheme: ColorScheme.fromSeed(
                    seedColor: Colors.teal,
                    brightness: Brightness.dark,
                  ),
                  useMaterial3: true,
                ),
                home: const PeopleScreen(),
              );
            },
          ),
        ),
      ),
    );
  }
}
