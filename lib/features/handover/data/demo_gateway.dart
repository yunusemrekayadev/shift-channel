import 'dart:async';

import '../domain/channel.dart';

class DemoGateway implements ChannelGateway {
  DemoGateway(this.store);

  final ChannelStore store;
  final _updates = StreamController<WorkChannel>.broadcast();
  final _posts = <WorkChannel, List<Post>>{};
  Future<void>? _initializing;
  bool online = true;

  @override
  bool get demo => true;

  Future<void> _load() => _initializing ??= _restore();

  Future<void> _restore() async {
    final cached = await Future.wait(
      WorkChannel.values.map(
        (channel) => store.timeline(channel, limit: 10000),
      ),
    );
    for (final (index, channel) in WorkChannel.values.indexed) {
      _posts[channel] = cached[index].where((post) => !post.pending).toList();
    }
    final hadHistory = _posts.values.any((posts) => posts.isNotEmpty);
    if (hadHistory) return;
    final now = DateTime.now().toUtc();
    final fixture = [
      (
        WorkChannel.operations,
        'morgan',
        'Night shift handover is ready. The east loading lane opens at 07:00.',
      ),
      (
        WorkChannel.operations,
        'aylin',
        'Safety walk complete. Use the marked route while the lane is closed.',
      ),
      (
        WorkChannel.operations,
        'morgan',
        'Please log deliveries in the dispatch channel after opening.',
      ),
      (
        WorkChannel.maintenance,
        'aylin',
        'The west pump remains isolated for inspection. Work order WO-208 is open.',
      ),
      (
        WorkChannel.dispatch,
        'morgan',
        'Dock 2 is available for the first inbound delivery.',
      ),
    ];
    for (final (index, (channel, author, body)) in fixture.indexed) {
      final time = now.subtract(Duration(minutes: 74 - index * 11));
      _record(
        Post(
          id: newId(time),
          channel: channel,
          bucket: bucketFor(time),
          timestamp: time,
          author: author,
          body: body,
        ),
        time,
      );
    }
  }

  Post _record(Post post, DateTime time) {
    final messages = _posts[post.channel]!;
    final previous = messages.where((item) => item.id == post.id).firstOrNull;
    if (previous != null) return previous;
    var highest = 0;
    for (final item in messages.where((item) => item.bucket == post.bucket)) {
      if (item.sequence! > highest) highest = item.sequence!;
    }
    final saved = Post(
      id: post.id,
      channel: post.channel,
      bucket: post.bucket,
      timestamp: time,
      author: post.author,
      body: post.body,
      sequence: highest + 1,
    );
    messages.add(saved);
    _updates.add(post.channel);
    return saved;
  }

  Future<void> incoming(WorkChannel channel) async {
    await _load();
    final now = DateTime.now().toUtc();
    _record(
      Post(
        id: newId(now),
        channel: channel,
        bucket: bucketFor(now),
        timestamp: now,
        author: 'morgan',
        body: 'Shift update received. I’ll check the handover log before the next round.',
      ),
      now,
    );
  }

  @override
  Future<Result<String>> authenticate(String key) async => const Ok('riley');

  @override
  Future<Result<Post>> send(String key, Post post) async {
    if (!online) return const Err(Issue.unavailable);
    await _load();
    return Ok(_record(post, DateTime.now().toUtc()));
  }

  @override
  Future<Result<List<PageWindow>>> changes(
    String key,
    WorkChannel channel,
    Map<String, int> after,
  ) async {
    if (!online) return const Err(Issue.unavailable);
    await _load();
    final newest = DateTime.now().toUtc();
    return Ok(
      List.generate(7, (index) {
        final bucket = bucketFor(newest.subtract(Duration(days: index)));
        final cursor = after[bucket] ?? 0;
        final available =
            _posts[channel]!
                .where(
                  (post) => post.bucket == bucket && post.sequence! > cursor,
                )
                .toList()
              ..sort((a, b) => a.sequence!.compareTo(b.sequence!));
        return PageWindow(
          bucket,
          available.take(24).toList(),
          available.length > 24,
        );
      }),
    );
  }

  @override
  Stream<WorkChannel?> events(String key) async* {
    yield null;
    yield* _updates.stream;
  }

  Future<void> close() => _updates.close();
}
