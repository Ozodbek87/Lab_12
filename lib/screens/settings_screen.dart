import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/settings_cubit.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _pageSizes = [10, 20, 50];
  static const _nationalityOptions = [
    ('us', 'US'),
    ('gb', 'GB'),
    ('fr', 'FR'),
    ('de', 'DE'),
    ('es', 'ES'),
    ('nl', 'NL'),
    ('dk', 'DK'),
    ('br', 'BR'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<SettingsCubit, Settings>(
        builder: (context, settings) {
          final cubit = context.read<SettingsCubit>();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark mode'),
                subtitle: const Text('Use dark theme across the app'),
                value: settings.darkMode,
                onChanged: cubit.setDarkMode,
              ),
              const Divider(height: 32),
              Text(
                'People per page',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                segments: _pageSizes
                    .map(
                      (size) => ButtonSegment<int>(
                        value: size,
                        label: Text('$size'),
                      ),
                    )
                    .toList(),
                selected: {settings.pageSize},
                onSelectionChanged: (selected) {
                  cubit.setPageSize(selected.first);
                },
              ),
              const Divider(height: 32),
              Text(
                'Nationalities',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                settings.nationalities.isEmpty
                    ? 'All nationalities (none selected)'
                    : 'Filtering by: ${settings.nationalities.map((c) => c.toUpperCase()).join(', ')}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _nationalityOptions.map((option) {
                  final (code, label) = option;
                  final selected = settings.nationalities.contains(code);
                  return FilterChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => cubit.toggleNationality(code),
                  );
                }).toList(),
              ),
              const Divider(height: 32),
              OutlinedButton.icon(
                onPressed: cubit.reset,
                icon: const Icon(Icons.restore),
                label: const Text('Reset settings'),
              ),
            ],
          );
        },
      ),
    );
  }
}
