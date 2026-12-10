import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/channel.dart';

bool allowedOrigin(Uri uri, {required bool allowLocal}) =>
    uri.userInfo.isEmpty &&
    uri.host.isNotEmpty &&
    !uri.hasQuery &&
    !uri.hasFragment &&
    (uri.path.isEmpty || uri.path == '/') &&
    (uri.scheme == 'https' ||
        (allowLocal &&
            uri.scheme == 'http' &&
            const {'127.0.0.1', 'localhost', '10.0.2.2'}.contains(uri.host)));

class WireException implements Exception {
  const WireException(this.issue);
  final Issue issue;
}

class HttpChannelGateway implements ChannelGateway {
  const HttpChannelGateway(this.client, this.origin);
  final http.Client client;
  final Uri origin;

  @override
  bool get demo => false;

  Future<T> _timeout<T>(Future<T> value) =>
      value.timeout(const Duration(seconds: 12));

  Future<Map<String, Object?>> _call(
    String key,
    String path, {
    Map<String, Object?>? data,
  }) async {
    final request = http.Request(
      data == null ? 'GET' : 'POST',
      origin.resolve(path),
    );
    request.followRedirects = false;
    request.headers['authorization'] = 'Bearer $key';
    if (data != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(data);
    }
    final response = await _timeout(
      http.Response.fromStream(await _timeout(client.send(request))),
    );
    if (response.statusCode == 200) {
      return object(jsonDecode(utf8.decode(response.bodyBytes)));
    }
    throw WireException(switch (response.statusCode) {
      400 || 413 || 415 => Issue.invalid,
      401 || 403 => Issue.unauthorized,
      409 => Issue.conflict,
      422 => Issue.expired,
      _ => Issue.unavailable,
    });
  }

  Future<Result<T>> _protect<T>(Future<T> Function() action) async {
    try {
      return Ok(await action());
    } on WireException catch (error) {
      return Err(error.issue);
    } on Exception {
      return const Err(Issue.unavailable);
    } on ArgumentError {
      return const Err(Issue.unavailable);
    }
  }

  @override
  Future<Result<String>> authenticate(String key) => _protect(() async {
    final member = field<String>(await _call(key, 'v1/session'), 'member');
    if (!validMember(member)) throw const FormatException('Invalid member');
    return member;
  });

  @override
  Future<Result<Post>> send(String key, Post post) => _protect(() async {
    final result = await _call(key, 'v1/send', data: post.submission());
    final saved = Post.fromJson(object(result['message']));
    if (saved.id != post.id ||
        saved.channel != post.channel ||
        saved.author != post.author) {
      throw const WireException(Issue.conflict);
    }
    return saved;
  });

  @override
  Future<Result<List<PageWindow>>> changes(
    String key,
    WorkChannel channel,
    Map<String, int> after,
  ) => _protect(() async {
    final recent = after.keys.toList()..sort((a, b) => b.compareTo(a));
    final result = await _call(
      key,
      'v1/changes',
      data: {
        'channel': channel.name,
        'after': {for (final bucket in recent.take(7)) bucket: after[bucket]},
      },
    );
    final pages = field<List<Object?>>(result, 'windows');
    if (pages.length > 7) throw const FormatException('Too many partitions');
    final seen = <String>{};
    return pages.map((value) {
      final page = object(value);
      final bucket = field<String>(page, 'bucket');
      final records = field<List<Object?>>(page, 'messages');
      if (records.length > 24 ||
          !RegExp(r'^\d{8}$').hasMatch(bucket) ||
          !seen.add(bucket)) {
        throw const FormatException('Invalid partition');
      }
      final posts = records
          .map((value) => Post.fromJson(object(value)))
          .toList();
      final more = field<bool>(page, 'more');
      if (more && posts.isEmpty) {
        throw const FormatException('Empty continuation page');
      }
      return PageWindow(bucket, posts, more);
    }).toList();
  });

  @override
  Stream<WorkChannel?> events(String key) {
    final url = origin
        .resolve('v1/events')
        .replace(scheme: origin.scheme == 'https' ? 'wss' : 'ws');
    final transport = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    late final StreamController<WorkChannel?> updates;
    WebSocket? active;
    StreamSubscription<dynamic>? frames;
    var cancelled = false;

    Future<void> connect() async {
      try {
        final socket = await WebSocket.connect(
          url.toString(),
          customClient: transport,
          headers: {'Authorization': 'Bearer $key'},
        );
        if (cancelled) {
          unawaited(socket.close());
          return;
        }
        active = socket..pingInterval = const Duration(seconds: 25);
        frames = socket.listen(
          (event) {
            if (event is! String || event.length > 256) return;
            try {
              final data = object(jsonDecode(event));
              final channel = data['type'] == 'ready'
                  ? null
                  : WorkChannel.values.byName(field(data, 'channel'));
              updates.add(channel);
            } on FormatException catch (error, stack) {
              updates.addError(error, stack);
            } on ArgumentError catch (error, stack) {
              updates.addError(error, stack);
            }
          },
          onError: updates.addError,
          onDone: () => unawaited(updates.close()),
        );
      } on Exception catch (error, stack) {
        if (!cancelled) {
          updates.addError(error, stack);
          unawaited(updates.close());
        }
      }
    }

    updates = StreamController(
      onListen: () => unawaited(connect()),
      onCancel: () {
        cancelled = true;
        unawaited(active?.close());
        unawaited(frames?.cancel());
        transport.close(force: true);
      },
    );
    return updates.stream;
  }

  void close() => client.close();
}
