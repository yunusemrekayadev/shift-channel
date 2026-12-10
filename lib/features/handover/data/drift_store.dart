import 'package:drift/drift.dart';

import '../domain/channel.dart';
import 'database.dart';
import 'vault.dart';

class DriftChannelStore implements ChannelStore {
  const DriftChannelStore(this.database, this.cipher);
  final ShiftDatabase database;
  final VaultCipher cipher;

  String _context(WorkChannel channel, String id) =>
      'shift-v1:${channel.name}:$id';

  Future<Post> _decode(Message message) async {
    final channel = WorkChannel.values.byName(message.channel);
    final payload = await cipher.open(
      message.payload,
      _context(channel, message.id),
    );
    return Post(
      id: message.id,
      channel: channel,
      bucket: message.bucket,
      timestamp: message.timestamp.toUtc(),
      sequence: message.sequence,
      issue: message.issue == null ? null : Issue.values.byName(message.issue!),
      author: field(payload, 'author'),
      body: field(payload, 'body'),
    );
  }

  Future<MessagesCompanion> _encode(Post post) async =>
      MessagesCompanion.insert(
        channel: post.channel.name,
        id: post.id,
        bucket: post.bucket,
        timestamp: post.timestamp,
        sequence: Value(post.sequence),
        payload: await cipher.seal({
          'author': post.author,
          'body': post.body,
        }, _context(post.channel, post.id)),
      );

  @override
  Future<List<Post>> timeline(WorkChannel channel, {int limit = 80}) async {
    final query = database.select(database.messages)
      ..where((row) => row.channel.equals(channel.name))
      ..orderBy([
        (row) => OrderingTerm.desc(row.timestamp),
        (row) => OrderingTerm.desc(row.bucket),
        (row) => OrderingTerm.desc(row.sequence),
        (row) => OrderingTerm.desc(row.id),
      ])
      ..limit(limit);
    return Future.wait((await query.get()).map(_decode));
  }

  @override
  Future<List<Post>> outbox() async {
    final query = database.select(database.messages)
      ..where((row) => row.sequence.isNull())
      ..orderBy([(row) => OrderingTerm.asc(row.timestamp)]);
    return Future.wait((await query.get()).map(_decode));
  }

  @override
  Future<void> enqueue(Post post) async {
    if (!post.pending) throw ArgumentError('Expected queued post');
    await database.into(database.messages).insert(await _encode(post));
  }

  @override
  Future<void> accept(Post post) async {
    if (post.pending) throw ArgumentError('Expected acknowledged post');
    await database
        .into(database.messages)
        .insertOnConflictUpdate(await _encode(post));
  }

  @override
  Future<void> failed(Post post, Issue issue) async {
    await (database.update(database.messages)..where(
          (row) =>
              row.channel.equals(post.channel.name) &
              row.id.equals(post.id) &
              row.sequence.isNull(),
        ))
        .write(MessagesCompanion(issue: Value(issue.name)));
  }

  @override
  Future<void> discard(Post post) async {
    await (database.delete(database.messages)..where(
          (row) =>
              row.channel.equals(post.channel.name) &
              row.id.equals(post.id) &
              row.sequence.isNull(),
        ))
        .go();
  }

  @override
  Future<Map<String, int>> checkpoints(WorkChannel channel) async => {
    for (final entry in await (database.select(
      database.checkpoints,
    )..where((row) => row.channel.equals(channel.name))).get())
      entry.bucket: entry.sequence,
  };

  @override
  Future<void> apply(WorkChannel channel, List<PageWindow> windows) =>
      database.transaction(() async {
        final saved = await checkpoints(channel);
        for (final window in windows) {
          var cursor = saved[window.bucket] ?? 0;
          for (final post in window.posts) {
            if (post.channel != channel ||
                post.bucket != window.bucket ||
                post.sequence != cursor + 1) {
              throw const FormatException('Non-contiguous timeline page');
            }
            await accept(post);
            cursor += 1;
          }
          if (cursor > (saved[window.bucket] ?? 0)) {
            await database
                .into(database.checkpoints)
                .insertOnConflictUpdate(
                  CheckpointsCompanion.insert(
                    channel: channel.name,
                    bucket: window.bucket,
                    sequence: cursor,
                  ),
                );
            saved[window.bucket] = cursor;
          }
        }
      });
}
