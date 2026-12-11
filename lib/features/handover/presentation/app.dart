import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/preferences.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/channel.dart';
import 'channel_cubit.dart';
import 'settings.dart';
import 'strings.dart';
import 'timeline.dart';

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
              theme: buildShiftTheme(Brightness.light),
              darkTheme: buildShiftTheme(Brightness.dark),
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
              theme: buildShiftTheme(Brightness.light),
              darkTheme: buildShiftTheme(Brightness.dark),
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
    const selectedIcons = [Icons.forum, Icons.settings];
    final selected = settings ? 1 : 0;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const ShiftMark(),
            const SizedBox(width: 10),
            Flexible(child: Text(l.app, overflow: TextOverflow.ellipsis)),
          ],
        ),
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
                  labelType: NavigationRailLabelType.all,
                  onDestinationSelected: (index) => context.go(paths[index]),
                  destinations: [
                    for (var i = 0; i < names.length; i++)
                      NavigationRailDestination(
                        icon: Icon(icons[i]),
                        selectedIcon: Icon(selectedIcons[i]),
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
                  selectedIcon: Icon(selectedIcons[0]),
                  label: names[0],
                ),
                NavigationDestination(
                  key: const ValueKey('nav-settings'),
                  icon: Icon(icons[1]),
                  selectedIcon: Icon(selectedIcons[1]),
                  label: names[1],
                ),
              ],
            ),
    );
  }
}

/// The app mark: a handover arrow pair on the night-shift gradient.
class ShiftMark extends StatelessWidget {
  const ShiftMark({this.size = 34, super.key});
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.shift;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: palette.hero,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        Icons.sync_alt_rounded,
        color: palette.accent,
        size: size * 0.58,
      ),
    );
  }
}

class ConnectionBadge extends StatelessWidget {
  const ConnectionBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final wire = context.select((ChannelCubit cubit) => cubit.state.wire);
    final theme = Theme.of(context);
    final palette = context.shift;
    final color = switch (wire) {
      WireState.live => palette.live,
      WireState.offline => theme.colorScheme.onSurfaceVariant,
      _ => palette.queued,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (wire == WireState.live)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            )
          else
            Icon(
              wire == WireState.offline
                  ? Icons.cloud_off_outlined
                  : Icons.sync_rounded,
              size: 15,
              color: color,
            ),
          const SizedBox(width: 6),
          Text(
            labels(context).wireLabel(wire),
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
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
    final palette = context.shift;
    final cubit = context.watch<ChannelCubit>();
    final state = cubit.state;
    final wide = MediaQuery.sizeOf(context).width >= 850;
    final list = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: palette.hero,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: -24,
                    bottom: -34,
                    child: Icon(
                      Icons.nights_stay_outlined,
                      size: 140,
                      color: palette.onHero.withValues(alpha: 0.1),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.heading,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: palette.onHero,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.roomsHelp,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.onHeroMuted,
                          ),
                        ),
                        if (state.queued > 0) ...[
                          const SizedBox(height: 14),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: palette.accent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.outbox_outlined,
                                    size: 16,
                                    color: palette.onAccent,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    l.outboxCount(state.queued),
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: palette.onAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (state.issue case final issue?)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 20,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.issueMessage(issue),
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text(l.channels, style: theme.textTheme.titleMedium),
            ),
            for (final channel in WorkChannel.values)
              _ChannelCard(
                channel: channel,
                selected: wide && state.channel == channel,
                onTap: wide
                    ? () => cubit.select(channel)
                    : () => context.push('/channels/${channel.name}'),
              ),
          ],
        ),
      ),
    );
    if (!wide) return list;
    return Row(
      children: [
        SizedBox(width: 360, child: list),
        const VerticalDivider(width: 1),
        Expanded(child: TimelinePanel(channel: state.channel)),
      ],
    );
  }
}

class _ChannelCard extends StatelessWidget {
  const _ChannelCard({
    required this.channel,
    required this.selected,
    required this.onTap,
  });
  final WorkChannel channel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = labels(context);
    final theme = Theme.of(context);
    final tint = context.shift.channel(channel);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      color: selected ? theme.colorScheme.secondaryContainer : null,
      child: ListTile(
        key: ValueKey('channel-${channel.name}'),
        contentPadding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: tint.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(channelIcon(channel), color: tint),
        ),
        title: Text(l.channelName(channel), style: theme.textTheme.titleMedium),
        subtitle: Text(l.channelDetail(channel)),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        onTap: onTap,
      ),
    );
  }
}
