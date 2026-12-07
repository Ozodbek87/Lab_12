import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/favourites_cubit.dart';
import '../models/person.dart';

class PersonDetailsScreen extends StatefulWidget {
  const PersonDetailsScreen({super.key, required this.person});

  final Person person;

  @override
  State<PersonDetailsScreen> createState() => _PersonDetailsScreenState();
}

class _PersonDetailsScreenState extends State<PersonDetailsScreen> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final favState = context.read<FavouritesCubit>().state;
    final storedNote = favState is FavouritesLoaded
        ? favState.findByUuid(widget.person.uuid)?.note
        : widget.person.note;
    _noteController = TextEditingController(
      text: storedNote ?? widget.person.note ?? '',
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    final colorScheme = Theme.of(context).colorScheme;
    return BlocConsumer<FavouritesCubit, FavouritesState>(
      listenWhen: (previous, current) =>
          previous is FavouritesLoaded &&
          current is FavouritesLoaded &&
          previous.exportCounter != current.exportCounter &&
          current.exportMessage != null,
      listener: (context, state) {
        if (state is FavouritesLoaded && state.exportMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.exportMessage!)),
          );
        }
      },
      builder: (context, favState) {
        final isFav = favState is FavouritesLoaded &&
            favState.isFavourite(person.uuid);
        final isExporting =
            favState is FavouritesLoaded && favState.exporting;
        return Scaffold(
          appBar: AppBar(
            title: Text(person.fullName),
            actions: [
              IconButton(
                tooltip: isFav ? 'Remove from favourites' : 'Add to favourites',
                icon: Icon(
                  isFav ? Icons.star : Icons.star_border,
                  color: isFav ? Colors.amber : null,
                ),
                onPressed: () =>
                    context.read<FavouritesCubit>().toggle(person),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: ClipOval(
                  child: Image.network(
                    person.picture,
                    width: 140,
                    height: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 140,
                      height: 140,
                      color: colorScheme.surfaceContainerHighest,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.person,
                        size: 64,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                person.fullName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${person.city}, ${person.country} · ${person.nat}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 24),
              _InfoTile(
                icon: Icons.email_outlined,
                label: 'Email',
                value: person.email,
              ),
              _InfoTile(
                icon: Icons.phone_outlined,
                label: 'Phone',
                value: person.phone,
              ),
              _InfoTile(
                icon: Icons.location_on_outlined,
                label: 'Address',
                value: '${person.city}, ${person.country}, ${person.postcode}',
              ),
              _InfoTile(
                icon: Icons.cake_outlined,
                label: 'Birthday',
                value: '${_formatDate(person.birthday)} (Age ${person.age})',
              ),
              _InfoTile(
                icon: Icons.public_outlined,
                label: 'Coordinates',
                value:
                    '${person.latitude.toStringAsFixed(4)}, ${person.longitude.toStringAsFixed(4)}',
              ),
              if (person.idValue != null && person.idValue!.isNotEmpty)
                _InfoTile(
                  icon: Icons.badge_outlined,
                  label: 'ID',
                  value: person.idValue!,
                ),
              if (isFav) ...[
                const Divider(height: 32),
                Text(
                  'Favourite note',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Add a short note...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: isExporting
                          ? null
                          : () => context
                              .read<FavouritesCubit>()
                              .exportFavourite(person),
                      icon: isExporting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.cloud_upload_outlined),
                      label: const Text('POST to DummyJSON'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await context
                            .read<FavouritesCubit>()
                            .updateNote(person.uuid, _noteController.text);
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Note saved')),
                        );
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save note'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}
