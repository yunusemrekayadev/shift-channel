import 'dart:math';

enum WorkChannel { operations, maintenance, dispatch }

enum Issue {
  invalid,
  unavailable,
  unauthorized,
  expired,
  conflict,
  storage,
  profile,
}

enum WireState { offline, connecting, live, polling }

sealed class Result<T> {
  const Result();
}

class Ok<T> extends Result<T> {
  const Ok(this.value);
  final T value;
}

class Err<T> extends Result<T> {
  const Err(this.issue);
  final Issue issue;
}

Map<String, Object?> object(Object? value) {
  if (value is Map<String, Object?>) return value;
  throw const FormatException('Expected an object');
}

T field<T>(Map<String, Object?> fields, String name) {
  if (fields[name] case final T result) return result;
  throw FormatException('Invalid field: $name');
}

String bucketFor(DateTime time) {
  final utc = time.toUtc();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${utc.year}${two(utc.month)}${two(utc.day)}';
}

String newId(DateTime time) {
  final random = Random.secure();
  final value = List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  return '${bucketFor(time)}-$value';
}

bool validKey(String key) => RegExp(r'^[a-f0-9]{64}$').hasMatch(key);
bool validMember(String member) =>
    RegExp(r'^[a-z][a-z0-9-]{1,23}$').hasMatch(member);
bool validBody(String text) =>
    text.trim().isNotEmpty &&
    text.trim().length <= 600 &&
    !RegExp(
      r'[\x00-\x09\x0b-\x1f\x7f-\x9f\u00ad\u061c\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]',
    ).hasMatch(text.trim().replaceAll('\r\n', '\n'));

class Post {
  const Post({
    required this.id,
    required this.channel,
    required this.bucket,
    required this.timestamp,
    required this.author,
    required this.body,
    this.sequence,
    this.issue,
  });

  factory Post.fromJson(Map<String, Object?> data) {
    final channel = WorkChannel.values.byName(field(data, 'channel'));
    final id = field<String>(data, 'id');
    final bucket = field<String>(data, 'bucket');
    final author = field<String>(data, 'author');
    final body = field<String>(data, 'body');
    final seq = field<int>(data, 'sequence');
    if (!RegExp(r'^\d{8}-[a-f0-9]{32}$').hasMatch(id) ||
        bucket != id.substring(0, 8) ||
        !validMember(author) ||
        !validBody(body) ||
        seq < 1) {
      throw const FormatException('Invalid post');
    }
    return Post(
      id: id,
      channel: channel,
      bucket: bucket,
      author: author,
      body: body,
      sequence: seq,
      timestamp: DateTime.parse(field(data, 'acceptedAt')).toUtc(),
    );
  }
  final String id;
  final WorkChannel channel;
  final String bucket;
  final DateTime timestamp;
  final String author;
  final String body;
  final int? sequence;
  final Issue? issue;

  bool get pending => sequence == null;
  bool get isBlocked => const {
    Issue.expired,
    Issue.invalid,
    Issue.conflict,
    Issue.profile,
  }.contains(issue);
  Map<String, Object> submission() => {
    'id': id,
    'channel': channel.name,
    'body': body,
  };
}

class PageWindow {
  const PageWindow(this.bucket, this.posts, this.more);
  final String bucket;
  final List<Post> posts;
  final bool more;
}

class Session {
  const Session(this.member, this.key);
  final String member;
  final String? key;
  bool get authorized => key != null;
}

abstract interface class SessionStore {
  Future<Session?> load();
  Future<void> save(Session session);
}

abstract interface class ChannelStore {
  Future<List<Post>> timeline(WorkChannel channel, {int limit = 80});
  Future<List<Post>> outbox();
  Future<void> enqueue(Post post);
  Future<void> accept(Post post);
  Future<void> failed(Post post, Issue issue);
  Future<void> discard(Post post);
  Future<Map<String, int>> checkpoints(WorkChannel channel);
  Future<void> apply(WorkChannel channel, List<PageWindow> windows);
}

abstract interface class ChannelGateway {
  bool get demo;
  Future<Result<String>> authenticate(String key);
  Future<Result<Post>> send(String key, Post post);
  Future<Result<List<PageWindow>>> changes(
    String key,
    WorkChannel channel,
    Map<String, int> after,
  );
  Stream<WorkChannel?> events(String key);
}
