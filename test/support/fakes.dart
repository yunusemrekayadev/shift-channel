import 'package:shift_channel/features/handover/domain/channel.dart';

class MemorySessions implements SessionStore {
  Session? value;

  @override
  Future<Session?> load() async => value;

  @override
  Future<void> save(Session session) async {
    value = session;
  }
}

class MemoryTimeline implements ChannelStore {
  final posts = <String, Post>{};
  final cursors = <WorkChannel, Map<String, int>>{};

  @override
  Future<void> accept(Post post) async {
    posts[post.id] = post;
  }

  @override
  Future<void> apply(WorkChannel channel, List<PageWindow> windows) async {
    final current = cursors.putIfAbsent(channel, () => {});
    for (final window in windows) {
      for (final post in window.posts) {
        posts[post.id] = post;
        current[window.bucket] = post.sequence!;
      }
    }
  }

  @override
  Future<Map<String, int>> checkpoints(WorkChannel channel) async =>
      Map.of(cursors[channel] ?? {});

  @override
  Future<void> discard(Post post) async {
    posts.remove(post.id);
  }

  @override
  Future<void> enqueue(Post post) async {
    posts[post.id] = post;
  }

  @override
  Future<void> failed(Post post, Issue issue) async {
    posts[post.id] = Post(
      id: post.id,
      channel: post.channel,
      bucket: post.bucket,
      timestamp: post.timestamp,
      author: post.author,
      body: post.body,
      issue: issue,
    );
  }

  @override
  Future<List<Post>> outbox() async =>
      posts.values.where((post) => post.pending).toList();

  @override
  Future<List<Post>> timeline(WorkChannel channel, {int limit = 80}) async {
    final relevant =
        posts.values.where((post) => post.channel == channel).toList()
          ..sort((left, right) => right.timestamp.compareTo(left.timestamp));
    return relevant.take(limit).toList();
  }
}
