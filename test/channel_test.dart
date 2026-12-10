import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shift_channel/features/handover/data/database.dart';
import 'package:shift_channel/features/handover/data/demo_gateway.dart';
import 'package:shift_channel/features/handover/data/drift_store.dart';
import 'package:shift_channel/features/handover/data/gateway.dart';
import 'package:shift_channel/features/handover/data/vault.dart';
import 'package:shift_channel/features/handover/domain/channel.dart';
import 'package:shift_channel/features/handover/presentation/channel_cubit.dart';

import 'support/fakes.dart';

void main() {
  final today = DateTime.utc(2026, 12, 11, 8);
  const channel = WorkChannel.operations;
  final key = 'a' * 64;
  Post post(String body, {String? id, int? sequence}) => Post(
    id: id ?? newId(today),
    channel: channel,
    bucket: bucketFor(today),
    timestamp: today,
    author: 'riley',
    body: body,
    sequence: sequence,
  );
  final cipher = VaultCipher(SecretKey(List.filled(32, 23)));

  test(
    'cancelling an idle event listener closes the WebSocket promptly',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final disconnected = Completer<void>();
      final ready = Completer<void>();
      server.listen((request) async {
        expect(
          request.headers.value(HttpHeaders.authorizationHeader),
          'Bearer $key',
        );
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((_) {}, onDone: disconnected.complete);
        socket.add('{"type":"ready"}');
      });
      final gateway = HttpChannelGateway(
        http.Client(),
        Uri.parse('http://127.0.0.1:${server.port}/'),
      );
      addTearDown(() async {
        gateway.close();
        await server.close(force: true);
      });
      final subscription = gateway.events(key).listen((event) {
        expect(event, isNull);
        ready.complete();
      });
      await ready.future.timeout(const Duration(seconds: 3));
      await subscription.cancel().timeout(const Duration(seconds: 3));
      await disconnected.future.timeout(const Duration(seconds: 3));
    },
  );

  test('authenticates ciphertext with its channel and message ID', () async {
    final first = await cipher.seal({
      'body': 'private update',
    }, 'operations:first');
    final second = await cipher.seal({
      'body': 'private update',
    }, 'operations:first');
    expect(first, isNot(second));
    expect(await cipher.open(first, 'operations:first'), {
      'body': 'private update',
    });
    await expectLater(
      cipher.open(first, 'operations:second'),
      throwsA(isA<SecretBoxAuthenticationError>()),
    );
  });

  test(
    'encrypts the Drift outbox and atomically advances contiguous checkpoints',
    () async {
      final db = ShiftDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final store = DriftChannelStore(db, cipher);
      final draft = post('Verify isolation at pump station.');
      await store.enqueue(draft);
      final raw = await db.select(db.messages).getSingle();
      expect(raw.payload, isNot(contains('isolation')));
      expect((await store.outbox()).single.body, draft.body);
      await store.failed(draft, Issue.unavailable);
      expect((await store.outbox()).single.issue, Issue.unavailable);
      final confirmed = post(draft.body, id: draft.id, sequence: 1);
      await store.accept(confirmed);
      expect(await store.outbox(), isEmpty);
      await expectLater(
        store.apply(channel, [
          PageWindow(draft.bucket, [confirmed], false),
          PageWindow(draft.bucket, [
            post('Skip a sequence', sequence: 3),
          ], false),
        ]),
        throwsFormatException,
      );
      expect(await store.checkpoints(channel), isEmpty);
      expect((await store.timeline(channel)).single.id, draft.id);
      await store.apply(channel, [
        PageWindow(draft.bucket, [
          confirmed,
          post('Second', sequence: 2),
        ], false),
      ]);
      expect(await store.checkpoints(channel), {draft.bucket: 2});
      expect(await store.timeline(channel), hasLength(2));
      final rejected = post('Expired message');
      await store.enqueue(rejected);
      await store.failed(rejected, Issue.expired);
      await store.discard(rejected);
      expect(await store.outbox(), isEmpty);
    },
  );

  test(
    'retains the outbox and reconciles peer messages after reconnect',
    () async {
      final db = ShiftDatabase(NativeDatabase.memory());
      final store = DriftChannelStore(db, cipher);
      final demo = DemoGateway(store);
      final cubit = ChannelCubit(
        store,
        MemorySessions(),
        demo,
        changeDemoConnection: (value) => demo.online = value,
        incomingDemo: demo.incoming,
      );
      addTearDown(() async {
        await cubit.close();
        await demo.close();
        await db.close();
      });
      Future<void> wait(bool Function() condition) async {
        for (var step = 0; step < 100 && !condition(); step++) {
          await Future<void>.delayed(const Duration(milliseconds: 15));
        }
        expect(condition(), isTrue);
      }

      await cubit.start();
      await wait(() => cubit.state.posts.isNotEmpty && !cubit.state.syncing);
      cubit.setDemoOnline(false);
      await cubit.compose(channel, 'Offline checklist completed.');
      expect(
        (await store.outbox()).single.body,
        'Offline checklist completed.',
      );
      await cubit.simulateIncoming();
      expect(
        cubit.state.posts.any(
          (post) => post.body.startsWith('Shift update received'),
        ),
        isFalse,
      );
      cubit.setDemoOnline(true);
      await wait(
        () =>
            cubit.state.posts.any(
              (post) => post.body.startsWith('Shift update received'),
            ) &&
            cubit.state.queued == 0,
      );
      expect(
        cubit.state.posts
            .singleWhere((post) => post.body == 'Offline checklist completed.')
            .pending,
        isFalse,
      );
      await cubit.select(WorkChannel.maintenance);
      expect(
        cubit.state.posts.every(
          (post) => post.channel == WorkChannel.maintenance,
        ),
        isTrue,
      );
    },
  );

  test('validates the REST wire format and keeps member credentials scoped to the origin', () async {
    final draft = post('Inspection complete.');
    Post serverPost = post(draft.body, id: draft.id, sequence: 1);
    final requests = <String>[];
    final client = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer $key');
      expect(request.followRedirects, isFalse);
      requests.add(request.url.path);
      final message = {
        ...serverPost.submission(),
        'acceptedAt': serverPost.timestamp.toIso8601String(),
        'author': serverPost.author,
        'bucket': serverPost.bucket,
        'sequence': serverPost.sequence,
      };
      final body = switch (request.url.path) {
        '/v1/session' => {'member': 'riley'},
        '/v1/send' => {'message': message},
        _ => {
          'windows': [
            {
              'bucket': draft.bucket,
              'more': false,
              'messages': [message],
            },
          ],
        },
      };
      return http.Response(jsonEncode(body), 200);
    });
    final origin = Uri.parse('https://shift.example/');
    final gateway = HttpChannelGateway(client, origin);
    expect((await gateway.authenticate(key) as Ok<String>).value, 'riley');
    expect((await gateway.send(key, draft) as Ok<Post>).value.sequence, 1);
    expect(
      (await gateway.changes(
        key,
        channel,
        {},
      ) as Ok<List<PageWindow>>).value.single.posts.single.id,
      draft.id,
    );
    expect(requests, ['/v1/session', '/v1/send', '/v1/changes']);
    serverPost = post('Wrong ID', sequence: 2);
    expect((await gateway.send(key, draft) as Err<Post>).issue, Issue.conflict);
    final unauthorized = HttpChannelGateway(
      MockClient((_) async => http.Response('{}', 401)),
      origin,
    );
    expect(
      (await unauthorized.authenticate(key) as Err<String>).issue,
      Issue.unauthorized,
    );
    expect(
      allowedOrigin(Uri.parse('http://127.0.0.1:8796'), allowLocal: true),
      isTrue,
    );
    expect(
      allowedOrigin(Uri.parse('http://127.0.0.1:8796'), allowLocal: false),
      isFalse,
    );
    expect(allowedOrigin(Uri.parse('https://x@y/'), allowLocal: true), isFalse);
  });

  test('a retained workspace is bound to the original operator', () async {
    final vault = MemorySessions()..value = const Session('riley', null);
    final gateway = HttpChannelGateway(
      MockClient((_) async => http.Response('{"member":"morgan"}', 200)),
      Uri.parse('https://shift.example'),
    );
    final cubit = ChannelCubit(MemoryTimeline(), vault, gateway);
    addTearDown(cubit.close);
    await cubit.start();
    expect((await cubit.connect(key) as Err<void>).issue, Issue.profile);
    expect((await cubit.connect('wrong') as Err<void>).issue, Issue.invalid);
    expect(cubit.state.member, 'riley');
    expect(cubit.state.authorized, isFalse);
    expect(
      await cubit.compose(channel, 'Store this offline.'),
      isA<Ok<void>>(),
    );
    expect(cubit.state.queued, 1);
  });
}
