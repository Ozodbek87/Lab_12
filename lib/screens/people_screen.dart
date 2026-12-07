import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/favourites_cubit.dart';
import '../cubit/people_cubit.dart';
import '../widgets/person_tile.dart';
import 'favourites_screen.dart';
import 'person_details_screen.dart';
import 'settings_screen.dart';

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('People'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const FavouritesScreen()),
            ),
            child: const Text('Favourites'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
            child: const Text('Settings'),
          ),
        ],
      ),
      body: BlocBuilder<PeopleCubit, PeopleState>(
        builder: (context, state) {
          return switch (state) {
            PeopleLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            PeopleError(:final message, :final seed) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48),
                      const SizedBox(height: 12),
                      Text(message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            context.read<PeopleCubit>().load(seed: seed),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            PeopleLoaded(
              :final people,
              :final seed,
              :final loadingMore,
              :final isOffline,
            ) =>
              BlocBuilder<FavouritesCubit, FavouritesState>(
                builder: (context, favState) {
                  final uuids = favState is FavouritesLoaded
                      ? favState.uuids
                      : const <String>{};
                  return Column(
                    children: [
                      if (isOffline)
                        MaterialBanner(
                          leading: const Icon(Icons.cloud_off),
                          content: const Text(
                            'Offline — showing cached people from your last session.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  context.read<PeopleCubit>().load(seed: seed),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: () =>
                              context.read<PeopleCubit>().refresh(),
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: people.length + 1,
                            itemBuilder: (context, index) {
                              if (index == people.length) {
                                return Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: OutlinedButton(
                                    onPressed: loadingMore || isOffline
                                        ? null
                                        : () => context
                                            .read<PeopleCubit>()
                                            .loadMore(),
                                    child: loadingMore
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            isOffline
                                                ? 'Offline (${people.length} cached)'
                                                : 'Load more (${people.length} shown)',
                                          ),
                                  ),
                                );
                              }
                              final person = people[index];
                              final isFav = uuids.contains(person.uuid);
                              return PersonTile(
                                person: person,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        PersonDetailsScreen(person: person),
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: isFav
                                      ? 'Remove from favourites'
                                      : 'Add to favourites',
                                  icon: Icon(
                                    isFav ? Icons.star : Icons.star_border,
                                    color: isFav ? Colors.amber : null,
                                  ),
                                  onPressed: () => context
                                      .read<FavouritesCubit>()
                                      .toggle(person),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
          };
        },
      ),
    );
  }
}
