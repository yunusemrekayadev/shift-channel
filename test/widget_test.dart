import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shift_channel/core/preferences.dart';
import 'package:shift_channel/features/handover/data/demo_gateway.dart';
import 'package:shift_channel/features/handover/presentation/app.dart';
import 'package:shift_channel/features/handover/presentation/channel_cubit.dart';

import 'support/fakes.dart';

void main() {
  Finder id(String key) => find.byKey(ValueKey(key));

  Future<void> boot(WidgetTester tester) async {
    tester.view.physicalSize = const Size(470, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = MemoryTimeline();
    final demo = DemoGateway(store);
    final cubit = ChannelCubit(
      store,
      MemorySessions(),
      demo,
      changeDemoConnection: (online) => demo.online = online,
      incomingDemo: demo.incoming,
    );
    await tester.pumpWidget(
      ShiftApp(
        preferences: const Preferences(null),
        createChannel: () => cubit,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder.hitTestable());
    await tester.pumpAndSettle();
  }

  testWidgets(
    'saves a message offline and changes its delivery state after reconnect',
    (tester) async {
      await boot(tester);
      await tap(tester, id('nav-settings'));
      await tap(tester, id('simulate-offline'));
      await tap(tester, id('nav-channels'));
      await tap(tester, id('channel-operations'));
      await tap(tester, id('send-message'));
      expect(
        find.text('Enter a message of up to 600 characters.'),
        findsOneWidget,
      );
      await tester.enterText(id('composer'), 'The loading lane is clear.');
      await tap(tester, id('send-message'));
      expect(find.text('The loading lane is clear.'), findsWidgets);
      expect(find.text('Queued'), findsOneWidget);
      await tap(tester, find.byTooltip('Settings'));
      await tap(tester, id('simulate-offline'));
      await tap(tester, id('nav-channels'));
      await tap(tester, id('channel-operations'));
      expect(find.text('Delivered'), findsOneWidget);
      expect(find.text('Queued'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
  );

  testWidgets('changes language and dark or light theme', (tester) async {
    await boot(tester);
    await tap(tester, id('nav-settings'));
    await tap(tester, id('theme'));
    await tap(tester, find.text('Dark').last);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tap(tester, id('language'));
    await tap(tester, find.text('Türkçe').last);
    expect(find.text('Vardiya Kanalı'), findsOneWidget);
    await tap(tester, id('theme'));
    await tap(tester, find.text('Açık').last);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    await tap(tester, id('nav-channels'));
    expect(find.text('Vardiya devri'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('shows a localized startup failure', (tester) async {
    await tester.pumpWidget(
      const ShiftApp(preferences: Preferences(null, language: 'tr')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Vardiya Kanalı başlatılamadı. Bağlantıyı veya cihaz depolamasını kontrol edin.',
      ),
      findsOneWidget,
    );
  });
}
