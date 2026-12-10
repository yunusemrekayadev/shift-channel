import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/channel.dart';
import 'channel_cubit.dart';
import 'settings.dart';
import 'strings.dart';
import 'timeline.dart';

ThemeData _theme(Brightness brightness) {
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff274f75),
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.surface,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: const NavigationBarThemeData(height: 66),
  );
}

class ShiftApp extends StatefulWidget {
  const ShiftApp({required this.preferences, this.createChannel, super.key});
  final Preferences preferences;
  final ChannelCubit Function()? createChannel;

  @override
  State<ShiftApp> createState() => _ShiftAppState();
}

class _ShiftAppState extends State<ShiftApp> {
  late final _router = GoRouter(
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            _Workspace(settings: state.uri.path == '/settings', child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const _RoomsView()),
          GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
        ],
      ),
      GoRoute(
        path: '/channels/:name',
        builder: (context, state) {
          final room = WorkChannel.values
              .where((room) => room.name == state.pathParameters['name'])
              .firstOrNull;
          return room == null
              ? Scaffold(body: Center(child: Text(labels(context).noPosts)))
              : TimelinePage(channel: room);
        },
      ),
    ],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final create = widget.createChannel;
    return BlocProvider(
      create: (_) => PreferencesCubit(widget.preferences),
      child: BlocBuilder<PreferencesCubit, Preferences>(
        builder: (context, preferences) {
          if (create == null) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: Locale(preferences.language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: _theme(Brightness.light),
              darkTheme: _theme(Brightness.dark),
              themeMode: preferences.theme,
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(child: Text(labels(context).configuration)),
                ),
              ),
            );
          }
          return BlocProvider(
            create: (_) => create()..start(),
            child: MaterialApp.router(
              routerConfig: _router,
              debugShowCheckedModeBanner: false,
              onGenerateTitle: (context) => labels(context).app,
              locale: Locale(preferences.language),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: _theme(Brightness.light),
              darkTheme: _theme(Brightness.dark),
              themeMode: preferences.theme,
            ),
          );
        },
      ),
    );
  }
}

class _Workspace extends StatelessWidget {
  const _Workspace({required this.settings, required this.child});
  final bool settings;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l = labels(context);
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final paths = ['/', '/settings'];
    final names = [l.channels, l.settings];
    const icons = [Icons.forum_outlined, Icons.settings_outlined];
    final selected = settings ? 1 : 0;
    return Scaffold(
      appBar: AppBar(
        leading: const Icon(Icons.space_dashboard_outlined),
        title: Text(l.app),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: ConnectionBadge(),
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: selected,
                  onDestinationSelected: (index) => context.go(paths[index]),
                  destinations: [
                    for (var i = 0; i < names.length; i++)
                      NavigationRailDestination(
                        icon: Icon(icons[i]),
                        label: Text(names[i]),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: child),
              ],
            )
          : child,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: (index) => context.go(paths[index]),
              destinations: [
                NavigationDestination(
                  key: const ValueKey('nav-channels'),
                  icon: Icon(icons[0]),
                  label: names[0],
                ),
                NavigationDestination(
                  key: const ValueKey('nav-settings'),
                  icon: Icon(icons[1]),
                  label: names[1],
                ),
              ],
            ),
    );
  }
}

class ConnectionBadge extends StatelessWidget {
  const ConnectionBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final wire = context.select((ChannelCubit cubit) => cubit.state.wire);
    final colors = Theme.of(context).colorScheme;
    final online = wire == WireState.live;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: online ? colors.primaryContainer : colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            online
                ? Icons.sensors
                : wire == WireState.offline
                ? Icons.cloud_off_outlined
                : Icons.sync,
            size: 17,
          ),
          const SizedBox(width: 5),
          Text(
            labels(context).wireLabel(wire),
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

class _RoomsView extends StatelessWidget {
  const _RoomsView();

  @override
  Widget build(BuildContext context) {
    final l = labels(context);
    final theme = Theme.of(context);
    final cubit = context.watch<ChannelCubit>();
    final state = cubit.state;
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final list = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          children: [
            Text(l.heading, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(l.roomsHelp, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 16),
            if (state.queued > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l.outboxCount(state.queued),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            if (state.issue case final issue?)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(l.issueMessage(issue)),
              ),
            for (final channel in WorkChannel.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  margin: EdgeInsets.zero,
                  color: wide && state.channel == channel
                      ? theme.colorScheme.primaryContainer
                      : theme.colorScheme.surfaceContainerLow,
                  child: ListTile(
                    key: ValueKey('channel-${channel.name}'),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.secondaryContainer,
                      child: Icon(channelIcon(channel)),
                    ),
                    title: Text(l.channelName(channel)),
                    subtitle: Text(l.channelDetail(channel)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: wide
                        ? () => cubit.select(channel)
                        : () => context.push('/channels/${channel.name}'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (!wide) return list;
    return Row(
      children: [
        SizedBox(width: 340, child: list),
        const VerticalDivider(width: 1),
        Expanded(child: TimelinePanel(channel: state.channel)),
      ],
    );
  }
}
