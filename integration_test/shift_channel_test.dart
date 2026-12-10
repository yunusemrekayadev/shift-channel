import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:shift_channel/core/preferences.dart';
import 'package:shift_channel/core/services.dart';
import 'package:shift_channel/features/handover/data/gateway.dart';
import 'package:shift_channel/features/handover/domain/channel.dart';
import 'package:shift_channel/features/handover/presentation/app.dart';
import 'package:shift_channel/features/handover/presentation/channel_cubit.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const live = String.fromEnvironment('SHIFT_BACKEND') == 'scylla';
  const key = String.fromEnvironment('SHIFT_TEST_KEY');
  const peerKey = String.fromEnvironment('SHIFT_TEST_PEER_KEY');
  const origin = String.fromEnvironment('SHIFT_API_URL');
  Finder id(String key) => find.byKey(ValueKey(key));
  Finder prose(String value) => find.text(value, findRichText: true);

  Future<void> waitFor(
    WidgetTester tester,
    Finder target, {
    int attempts = 160,
  }) async {
    for (var step = 0; step < attempts; step++) {
      if (target.evaluate().isNotEmpty) return;
      final error = find.byType(SnackBar).evaluate().firstOrNull?.widget;
      if (error case SnackBar(content: Text(data: final String text))) {
        fail('The app showed $text');
      }
      await tester.pump(const Duration(milliseconds: 125));
    }
    expect(target, findsWidgets);
  }

  Future<void> click(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 350));
    final visible = finder.hitTestable();
    await waitFor(tester, visible);
    await tester.tap(visible.first);
    await tester.pump(const Duration(milliseconds: 350));
  }

  testWidgets(
    'restores the offline outbox and catches up with another operator',
    (tester) async {
      final scope = newId(DateTime.now());
      final localMessage = 'Dock checklist complete ${scope.substring(9, 15)}.';
      final missedMessage = 'New lane assignment ${scope.substring(9, 15)}.';
      final freshMessage = 'Live gate confirmation ${scope.substring(9, 15)}.';
      late ChannelCubit cubit;
      var services = await buildServices(namespace: scope);
      final peer = live
          ? HttpChannelGateway(http.Client(), Uri.parse(origin))
          : null;
      addTearDown(() async {
        await cubit.close();
        await services.reset();
        peer?.close();
      });
      Future<void> show() async {
        cubit = services<ChannelCubit>();
        await tester.pumpWidget(
          ShiftApp(
            preferences: const Preferences(null),
            createChannel: () => cubit,
          ),
        );
        await waitFor(tester, id('nav-channels'));
      }

      Future<void> openOperations() async {
        await click(tester, id('nav-channels'));
        await click(tester, id('channel-operations'));
        await waitFor(tester, id('composer'));
      }

      Future<void> signIn() async {
        await click(tester, id('nav-settings'));
        await tester.enterText(id('access-key'), key);
        await click(tester, id('connect'));
        await waitFor(tester, find.text('Connected'));
        await waitFor(tester, find.text('Live'));
      }

      Future<void> remotePost(String body) async {
        final timestamp = DateTime.now().toUtc();
        final post = Post(
          id: newId(timestamp),
          channel: WorkChannel.operations,
          bucket: bucketFor(timestamp),
          timestamp: timestamp,
          author: 'morgan',
          body: body,
        );
        expect(await peer!.send(peerKey, post), isA<Ok<Post>>());
      }

      await show();
      if (live) {
        expect(key, hasLength(64));
        expect(peerKey, hasLength(64));
        await signIn();
        await click(tester, find.text('Disconnect'));
        await waitFor(tester, id('access-key'));
        await remotePost(missedMessage);
      } else {
        await waitFor(tester, find.text('Live'));
        await click(tester, id('nav-settings'));
        await click(tester, id('simulate-offline'));
      }
      await openOperations();
      await tester.enterText(id('composer'), localMessage);
      await click(tester, id('send-message'));
      await waitFor(tester, prose(localMessage));
      await waitFor(tester, find.text('Queued'));
      expect(await services<ChannelStore>().outbox(), hasLength(1));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 300));
      await cubit.close();
      await services.reset();
      services = await buildServices(namespace: scope);
      await show();
      if (live) {
        await openOperations();
        await waitFor(tester, find.text('Queued'));
        await click(tester, find.byTooltip('Settings'));
        await signIn();
      }
      await openOperations();
      await waitFor(tester, prose(localMessage));
      await waitFor(tester, find.text('Delivered'));
      if (live) {
        await waitFor(tester, prose(missedMessage));
        await remotePost(freshMessage);
        await waitFor(tester, prose(freshMessage), attempts: 64);
      }
      final cached = await services<ChannelStore>().timeline(
        WorkChannel.operations,
      );
      expect(cached.where((post) => post.body == localMessage), hasLength(1));
      expect(await services<ChannelStore>().outbox(), isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 300));
    },
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
