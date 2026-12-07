import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/favourites_cubit.dart';
import '../models/person.dart';
import '../widgets/person_tile.dart';
import 'person_details_screen.dart';

class FavouritesScreen extends StatefulWidget {
  const FavouritesScreen({super.key});

  @override
  State<FavouritesScreen> createState() => _FavouritesScreenState();
}

class _FavouritesScreenState extends State<FavouritesScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final current = context.read<FavouritesCubit>().state;
    if (current is FavouritesLoaded && current.query.isNotEmpty) {
      _searchController.text = current.query;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _editNote(BuildContext context, Person person) async {
    final controller = TextEditingController(text: person.note ?? '');
    final cubit = context.read<FavouritesCubit>();
    final saved = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Note for ${person.firstName}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Write a short note...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved != null) {
      await cubit.updateNote(person.uuid, saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<FavouritesCubit, FavouritesState>(
      builder: (context, state) {
        final totalCount = state is FavouritesLoaded ? state.totalCount : 0;
        final stats = state is FavouritesLoaded ? state.stats : null;
        final recentSearches =
            state is FavouritesLoaded ? state.recentSearches : const <String>[];

        return Scaffold(
          appBar: AppBar(
            title: Text('Favourites ($totalCount)'),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Search favourites by name...',
                    border: const OutlineInputBorder(),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                              context.read<FavouritesCubit>().search('');
                            },
                          ),
                  ),
                  onChanged: (value) {
                    setState(() {});
                    context.read<FavouritesCubit>().search(value);
                  },
                  onSubmitted: (value) {
                    context.read<FavouritesCubit>().submitSearch(value);
                  },
                ),
              ),
              if (recentSearches.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Recent:',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        ...recentSearches.map(
                          (term) => ActionChip(
                            label: Text(term),
                            onPressed: () {
                              _searchController.text = term;
                              setState(() {});
                              context
                                  .read<FavouritesCubit>()
                                  .submitSearch(term);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (stats != null && totalCount > 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SizedBox(
                        width: double.infinity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              stats.averageAge == null
                                  ? 'Statistics'
                                  : 'Average age: ${stats.averageAge!.toStringAsFixed(1)} yrs',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            if (stats.byNationality.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: stats.byNationality.entries
                                    .map(
                                      (entry) => Chip(
                                        visualDensity: VisualDensity.compact,
                                        label: Text(
                                          '${entry.key}: ${entry.value}',
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: switch (state) {
                  FavouritesLoading() => const Center(
                      child: CircularProgressIndicator(),
                    ),
                  FavouritesLoaded(:final people, :final query)
                      when people.isEmpty =>
                    Center(
                      child: Text(
                        query.trim().isEmpty
                            ? 'No favourites saved yet.'
                            : 'No favourites match "$query".',
                      ),
                    ),
                  FavouritesLoaded(:final people) => ListView.builder(
                      itemCount: people.length,
                      itemBuilder: (context, index) {
                        final person = people[index];
                        return Dismissible(
                          key: ValueKey(person.uuid),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Theme.of(context).colorScheme.error,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Icon(
                              Icons.delete,
                              color: Theme.of(context).colorScheme.onError,
                            ),
                          ),
                          onDismissed: (_) => context
                              .read<FavouritesCubit>()
                              .remove(person.uuid),
                          child: Column(
                            children: [
                              PersonTile(
                                person: person,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        PersonDetailsScreen(person: person),
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Edit note',
                                  icon: Icon(
                                    person.note != null &&
                                            person.note!.isNotEmpty
                                        ? Icons.sticky_note_2
                                        : Icons.note_add_outlined,
                                  ),
                                  onPressed: () => _editNote(context, person),
                                ),
                              ),
                              if (person.note != null &&
                                  person.note!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    72,
                                    0,
                                    16,
                                    8,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      person.note!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            fontStyle: FontStyle.italic,
                                          ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
