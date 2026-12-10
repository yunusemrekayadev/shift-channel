import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/channel.dart';

class ChannelState {
  const ChannelState({
    this.channel = WorkChannel.operations,
    this.posts = const [],
    this.queued = 0,
    this.wire = WireState.offline,
    this.loading = true,
    this.sending = false,
    this.syncing = false,
    this.hasMore = false,
    this.member,
    this.authorized = false,
    this.issue,
    this.demoOnline = true,
  });

  final WorkChannel channel;
  final List<Post> posts;
  final int queued;
  final WireState wire;
  final bool loading;
  final bool sending;
  final bool syncing;
  final bool hasMore;
  final String? member;
  final bool authorized;
  final Issue? issue;
  final bool demoOnline;

  ChannelState update({
    WorkChannel? channel,
    List<Post>? posts,
    int? queued,
    WireState? wire,
    bool? loading,
    bool? sending,
    bool? syncing,
    bool? hasMore,
    String? member,
    bool? authorized,
    Issue? issue,
    bool clearIssue = false,
    bool? demoOnline,
  }) => ChannelState(
    channel: channel ?? this.channel,
    posts: posts ?? this.posts,
    queued: queued ?? this.queued,
    wire: wire ?? this.wire,
    loading: loading ?? this.loading,
    sending: sending ?? this.sending,
    syncing: syncing ?? this.syncing,
    hasMore: hasMore ?? this.hasMore,
    member: member ?? this.member,
    authorized: authorized ?? this.authorized,
    issue: clearIssue ? null : issue ?? this.issue,
    demoOnline: demoOnline ?? this.demoOnline,
  );
}

class ChannelCubit extends Cubit<ChannelState> {
  ChannelCubit(
    this.store,
    this.sessions,
    this.gateway, {
    this.changeDemoConnection,
    this.incomingDemo,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now,
       super(const ChannelState());

  final ChannelStore store;
  final SessionStore sessions;
  final ChannelGateway gateway;
  final DateTime Function() clock;
  final void Function(bool)? changeDemoConnection;
  final Future<void> Function(WorkChannel)? incomingDemo;
  Session? _session;
  StreamSubscription<WorkChannel?>? _events;
  Timer? _poll;
  Timer? _retry;
  int _waitSeconds = 2;
  int _generation = 0;
  int _read = 0;
  int _limit = 80;
  bool _running = false;
  bool _again = false;
  bool _closing = false;
  bool _busyProfile = false;
  Future<void>? _finished;
  Future<void>? _currentSync;

  bool get demo => gateway.demo;
  String? get _key => _session?.key;

  void _emit(ChannelState next) {
    if (!_closing && !isClosed) emit(next);
  }

  Future<void> start() async {
    try {
      _session = demo ? const Session('riley', 'demo') : await sessions.load();
      _emit(
        state.update(
          loading: false,
          member: _session?.member,
          authorized: _key != null,
        ),
      );
      await _readTimeline();
      if (_key != null && !_closing) {
        _poll = Timer.periodic(
          const Duration(seconds: 20),
          (_) => unawaited(sync()),
        );
        _watch();
        unawaited(sync());
      }
    } on Exception {
      _emit(state.update(loading: false, issue: Issue.storage));
    }
  }

  Future<void> _readTimeline() async {
    final token = ++_read;
    final channel = state.channel;
    final limit = _limit;
    final posts = await store.timeline(channel, limit: limit + 1);
    final pending = await store.outbox();
    if (token == _read) {
      _emit(
        state.update(
          posts: posts.take(limit).toList(),
          queued: pending.length,
          hasMore: posts.length > limit,
        ),
      );
    }
  }

  Future<void> select(WorkChannel channel) async {
    if (state.channel == channel) return;
    _limit = 80;
    _emit(state.update(channel: channel, posts: const [], hasMore: false));
    try {
      await _readTimeline();
    } on Exception {
      _emit(state.update(issue: Issue.storage));
    }
  }

  Future<void> older() async {
    _limit += 80;
    try {
      await _readTimeline();
    } on Exception {
      _emit(state.update(issue: Issue.storage));
    }
  }

  Future<Result<void>> compose(WorkChannel channel, String body) async {
    final member = _session?.member;
    if (member == null) return const Err(Issue.unauthorized);
    if (!validBody(body)) return const Err(Issue.invalid);
    if (state.sending) return const Err(Issue.unavailable);
    _emit(state.update(sending: true));
    try {
      final time = clock().toUtc();
      await store.enqueue(
        Post(
          id: newId(time),
          channel: channel,
          bucket: bucketFor(time),
          timestamp: time,
          author: member,
          body: body.trim().replaceAll('\r\n', '\n'),
        ),
      );
      await _readTimeline();
      unawaited(sync());
      return const Ok(null);
    } on Exception {
      return const Err(Issue.storage);
    } finally {
      _emit(state.update(sending: false));
    }
  }

  Future<Result<void>> discard(Post post) async {
    if (!post.isBlocked || !post.pending) return const Err(Issue.invalid);
    try {
      await store.discard(post);
      await _readTimeline();
      return const Ok(null);
    } on Exception {
      return const Err(Issue.storage);
    }
  }

  Future<Result<void>> connect(String key) async {
    if (!validKey(key)) return const Err(Issue.invalid);
    if (_busyProfile) return const Err(Issue.unavailable);
    _busyProfile = true;
    try {
      final result = await gateway.authenticate(key);
      switch (result) {
        case Err(:final issue):
          return Err(issue);
        case Ok(:final value):
          if (_session != null && _session!.member != value) {
            return const Err(Issue.profile);
          }
          if (_closing) return const Err(Issue.unavailable);
          await _changeSession(Session(value, key));
          return const Ok(null);
      }
    } on Exception {
      return const Err(Issue.storage);
    } finally {
      _busyProfile = false;
    }
  }

  Future<Result<void>> disconnect() async {
    if (_session == null || _busyProfile) return const Err(Issue.invalid);
    _busyProfile = true;
    try {
      await _changeSession(Session(_session!.member, null));
      return const Ok(null);
    } on Exception {
      return const Err(Issue.storage);
    } finally {
      _busyProfile = false;
    }
  }

  Future<void> _changeSession(Session session) async {
    await sessions.save(session);
    if (_closing) return;
    _session = session;
    _generation += 1;
    _waitSeconds = 2;
    _poll?.cancel();
    _retry?.cancel();
    final current = _events;
    _events = null;
    unawaited(current?.cancel());
    _emit(
      state.update(
        member: session.member,
        authorized: session.authorized,
        wire: WireState.offline,
        clearIssue: true,
      ),
    );
    if (session.authorized) {
      _poll = Timer.periodic(
        const Duration(seconds: 20),
        (_) => unawaited(sync()),
      );
      _watch();
      unawaited(sync());
    }
  }

  void _watch() {
    final key = _key;
    if (_closing || key == null || !state.demoOnline || _events != null) return;
    final generation = _generation;
    _emit(state.update(wire: WireState.connecting));
    void lost() {
      if (generation != _generation || _closing) return;
      _events = null;
      _emit(state.update(wire: WireState.polling));
      _retry?.cancel();
      _retry = Timer(Duration(seconds: _waitSeconds), _watch);
      _waitSeconds = (_waitSeconds * 2).clamp(2, 30);
    }

    _events = gateway
        .events(key)
        .listen(
          (_) {
            if (generation != _generation || _closing) return;
            _waitSeconds = 2;
            _emit(state.update(wire: WireState.live));
            unawaited(sync());
          },
          onError: (Object _) => lost(),
          onDone: lost,
          cancelOnError: true,
        );
  }

  void setDemoOnline(bool online) {
    if (!demo || _closing) return;
    changeDemoConnection?.call(online);
    _generation += 1;
    _retry?.cancel();
    final previous = _events;
    _events = null;
    unawaited(previous?.cancel());
    _emit(state.update(demoOnline: online, wire: WireState.offline));
    if (online) {
      _watch();
      unawaited(sync());
    }
  }

  Future<void> simulateIncoming() async {
    await incomingDemo?.call(state.channel);
  }

  Future<void> sync() async {
    final key = _key;
    if (key == null || !state.demoOnline || _closing) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    _emit(state.update(syncing: true, clearIssue: true));
    final work = _exchange(key, _generation);
    _currentSync = work;
    try {
      await work;
    } finally {
      _currentSync = null;
      _running = false;
      _emit(state.update(syncing: false));
      final repeat = _again;
      _again = false;
      if (repeat && !_closing) unawaited(sync());
    }
  }

  bool _current(int generation) => !_closing && generation == _generation;

  Future<void> _exchange(String key, int generation) async {
    try {
      for (final post in (await store.outbox()).where(
        (post) => !post.isBlocked,
      )) {
        if (!_current(generation)) return;
        final result = await gateway.send(key, post);
        if (!_current(generation)) return;
        switch (result) {
          case Ok(:final value):
            await store.accept(value);
          case Err(:final issue):
            await store.failed(post, issue);
            if (issue == Issue.unavailable || issue == Issue.unauthorized) {
              await _interrupted(issue, generation);
              return;
            }
        }
      }
      final selected = state.channel;
      for (final channel in [
        selected,
        ...WorkChannel.values.where((item) => item != selected),
      ]) {
        var more = true;
        for (var page = 0; page < 12 && more; page++) {
          if (!_current(generation)) return;
          final result = await gateway.changes(
            key,
            channel,
            await store.checkpoints(channel),
          );
          if (!_current(generation)) return;
          switch (result) {
            case Ok(:final value):
              await store.apply(channel, value);
              more = value.any((window) => window.more);
            case Err(:final issue):
              await _interrupted(issue, generation);
              return;
          }
        }
        _again = _again || more;
      }
      if (_current(generation)) {
        await _readTimeline();
        if (state.wire == WireState.offline) {
          _emit(state.update(wire: WireState.polling));
        }
      }
    } on Exception {
      if (_current(generation)) _emit(state.update(issue: Issue.storage));
    }
  }

  Future<void> _interrupted(Issue issue, int generation) async {
    if (!_current(generation)) return;
    if (issue == Issue.unauthorized && _session != null && !_busyProfile) {
      await _changeSession(Session(_session!.member, null));
    }
    _emit(state.update(issue: issue, wire: WireState.offline));
    await _readTimeline();
  }

  @override
  Future<void> close() async {
    if (_finished case final current?) {
      await current;
      return;
    }
    final done = Completer<void>();
    _finished = done.future;
    _closing = true;
    _poll?.cancel();
    _retry?.cancel();
    try {
      await _events?.cancel();
      await _currentSync;
    } finally {
      await super.close();
      done.complete();
    }
  }
}
