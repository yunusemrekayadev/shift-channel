import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/preferences.dart';
import '../domain/channel.dart';
import 'channel_cubit.dart';
import 'strings.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _key = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<void> _access({required bool connect}) async {
    final l = labels(context);
    final cubit = context.read<ChannelCubit>();
    final key = _key.text.trim();
    if (connect && !validKey(key)) {
      showMessage(context, l.invalidKey);
      return;
    }
    setState(() => _busy = true);
    final result = connect
        ? await cubit.connect(key)
        : await cubit.disconnect();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (result) {
      case Ok():
        _key.clear();
      case Err(:final issue):
        showMessage(context, l.issueMessage(issue));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = labels(context);
    final cubit = context.watch<ChannelCubit>();
    final preferences = context.watch<PreferencesCubit>();
    final names = {
      ThemeMode.system: l.system,
      ThemeMode.light: l.light,
      ThemeMode.dark: l.dark,
    };
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
          children: [
            Text(l.settings, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 22),
            DropdownButtonFormField<ThemeMode>(
              key: const ValueKey('theme'),
              initialValue: preferences.state.theme,
              decoration: InputDecoration(labelText: l.theme),
              items: [
                for (final item in names.entries)
                  DropdownMenuItem(value: item.key, child: Text(item.value)),
              ],
              onChanged: (value) async {
                if (value != null &&
                    !await preferences.setTheme(value) &&
                    context.mounted) {
                  showMessage(context, l.storage);
                }
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const ValueKey('language'),
              initialValue: preferences.state.language,
              decoration: InputDecoration(labelText: l.language),
              items: const [
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'tr', child: Text('Türkçe')),
              ],
              onChanged: (value) async {
                if (value != null &&
                    !await preferences.setLanguage(value) &&
                    context.mounted) {
                  showMessage(context, l.storage);
                }
              },
            ),
            const SizedBox(height: 24),
            if (cubit.demo) ...[
              Text(l.demo, style: Theme.of(context).textTheme.titleLarge),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                key: const ValueKey('simulate-offline'),
                title: Text(l.simulateOffline),
                value: !cubit.state.demoOnline,
                onChanged: (offline) => cubit.setDemoOnline(!offline),
              ),
              OutlinedButton(
                onPressed: () => cubit.simulateIncoming(),
                child: Text(l.incoming),
              ),
            ] else if (cubit.state.authorized) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.verified_user_outlined),
                title: Text(l.connected),
                subtitle: Text(cubit.state.member ?? ''),
              ),
              OutlinedButton(
                onPressed: _busy ? null : () => _access(connect: false),
                child: Text(l.disconnect),
              ),
            ] else ...[
              TextField(
                key: const ValueKey('access-key'),
                controller: _key,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(labelText: l.key),
              ),
              const SizedBox(height: 10),
              FilledButton(
                key: const ValueKey('connect'),
                onPressed: _busy ? null : () => _access(connect: true),
                child: Text(l.connect),
              ),
            ],
            if (_busy) LinearProgressIndicator(semanticsLabel: l.connecting),
          ],
        ),
      ),
    );
  }
}
