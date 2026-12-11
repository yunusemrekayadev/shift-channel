import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/preferences.dart';
import '../../../core/theme.dart';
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
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text(
                l.settings,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            _Section(
              icon: Icons.tune_rounded,
              title: l.preferences,
              children: [
                DropdownButtonFormField<ThemeMode>(
                  key: const ValueKey('theme'),
                  initialValue: preferences.state.theme,
                  borderRadius: BorderRadius.circular(16),
                  decoration: InputDecoration(
                    labelText: l.theme,
                    prefixIcon: const Icon(Icons.palette_outlined),
                  ),
                  items: [
                    for (final item in names.entries)
                      DropdownMenuItem(
                        value: item.key,
                        child: Text(item.value),
                      ),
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
                  borderRadius: BorderRadius.circular(16),
                  decoration: InputDecoration(
                    labelText: l.language,
                    prefixIcon: const Icon(Icons.translate_rounded),
                  ),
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
              ],
            ),
            _Section(
              icon: cubit.demo ? Icons.science_outlined : Icons.link_rounded,
              title: cubit.demo ? l.demo : l.connection,
              children: [
                if (cubit.demo) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    key: const ValueKey('simulate-offline'),
                    title: Text(l.simulateOffline),
                    value: !cubit.state.demoOnline,
                    onChanged: (offline) => cubit.setDemoOnline(!offline),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => cubit.simulateIncoming(),
                    icon: const Icon(Icons.move_to_inbox_outlined),
                    label: Text(l.incoming),
                  ),
                ] else if (cubit.state.authorized) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.verified_user_rounded,
                      color: context.shift.live,
                    ),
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
                    decoration: InputDecoration(
                      labelText: l.key,
                      prefixIcon: const Icon(Icons.key_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const ValueKey('connect'),
                    onPressed: _busy ? null : () => _access(connect: true),
                    icon: const Icon(Icons.login_rounded),
                    label: Text(l.connect),
                  ),
                ],
                if (_busy) ...[
                  const SizedBox(height: 12),
                  LinearProgressIndicator(semanticsLabel: l.connecting),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.children,
  });
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}
