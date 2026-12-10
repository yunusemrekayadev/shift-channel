import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../domain/channel.dart';
import 'channel_cubit.dart';
import 'strings.dart';

class TimelinePage extends StatelessWidget {
  const TimelinePage({required this.channel, super.key});
  final WorkChannel channel;

  @override
  Widget build(BuildContext context) {
    final l = labels(context);
    final cubit = context.read<ChannelCubit>();
    return Scaffold(
      appBar: AppBar(
        title: Text(l.channelName(channel)),
        actions: [
          IconButton(
            tooltip: l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go('/settings'),
          ),
          IconButton(
            tooltip: l.sync,
            icon: const Icon(Icons.sync),
            onPressed: () => cubit.sync(),
          ),
        ],
      ),
      body: SafeArea(top: false, child: TimelinePanel(channel: channel)),
    );
  }
}

class TimelinePanel extends StatefulWidget {
  const TimelinePanel({required this.channel, super.key});
  final WorkChannel channel;

  @override
  State<TimelinePanel> createState() => _TimelinePanelState();
}

class _TimelinePanelState extends State<TimelinePanel> {
  final _input = TextEditingController();
  final _drafts = <WorkChannel, String>{};
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    _select();
  }

  @override
  void didUpdateWidget(TimelinePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channel != widget.channel) {
      _drafts[oldWidget.channel] = _input.text;
      _input.text = _drafts[widget.channel] ?? '';
      _invalid = false;
      _select();
    }
  }

  void _select() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ChannelCubit>().select(widget.channel);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final l = labels(context);
    final content = _input.text;
    final channel = widget.channel;
    final result = await context.read<ChannelCubit>().compose(channel, content);
    if (!mounted) return;
    switch (result) {
      case Ok():
        if (widget.channel == channel && _input.text == content) _input.clear();
        if (widget.channel != channel) _drafts.remove(channel);
      case Err(issue: Issue.invalid):
        if (widget.channel == channel) setState(() => _invalid = true);
      case Err(:final issue):
        showMessage(context, l.issueMessage(issue));
    }
  }

  Future<void> _discard(Post post) async {
    final l = labels(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.discard),
        content: Text(l.discardPrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.discard),
          ),
        ],
      ),
    );
    if (!mounted || yes != true) return;
    final result = await context.read<ChannelCubit>().discard(post);
    if (mounted && result is Err<void>) {
      showMessage(context, l.issueMessage(result.issue));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<ChannelCubit>();
    final state = cubit.state;
    final l = labels(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final posts = state.channel == widget.channel
        ? state.posts
        : const <Post>[];
    final ready = state.member != null;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Icon(
                channelIcon(widget.channel),
                size: 20,
                color: colors.primary,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  l.channelDetail(widget.channel),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (state.queued > 0)
                Flexible(
                  child: Text(
                    l.outboxCount(state.queued),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (state.issue case final issue?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              l.issueMessage(issue),
              style: TextStyle(color: colors.error),
            ),
          ),
        if (state.syncing) LinearProgressIndicator(semanticsLabel: l.syncing),
        const Divider(height: 1),
        Expanded(
          child: posts.isEmpty
              ? Center(
                  child: state.loading
                      ? const CircularProgressIndicator()
                      : Text(l.noPosts),
                )
              : ListView.builder(
                  key: ValueKey('messages-${widget.channel.name}'),
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: posts.length + (state.hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == posts.length) {
                      return Center(
                        child: TextButton(
                          onPressed: cubit.older,
                          child: Text(l.loadOlder),
                        ),
                      );
                    }
                    final item = posts[index];
                    return _Bubble(
                      key: ValueKey(item.id),
                      post: item,
                      own: item.author == state.member,
                      onDiscard: item.pending && item.isBlocked
                          ? () => _discard(item)
                          : null,
                    );
                  },
                ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: ready
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('composer'),
                        controller: _input,
                        onChanged: (_) {
                          if (_invalid) setState(() => _invalid = false);
                        },
                        maxLength: 600,
                        textCapitalization: TextCapitalization.sentences,
                        keyboardType: TextInputType.multiline,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: l.composer,
                          counterText: '',
                          errorText: _invalid ? l.invalid : null,
                          filled: true,
                          fillColor: colors.surfaceContainerLow,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      key: const ValueKey('send-message'),
                      onPressed: state.sending ? null : _post,
                      icon: const Icon(Icons.send_outlined),
                      tooltip: l.send,
                    ),
                  ],
                )
              : Text(l.signInToPost),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.post,
    required this.own,
    this.onDiscard,
    super.key,
  });
  final Post post;
  final bool own;
  final VoidCallback? onDiscard;

  @override
  Widget build(BuildContext context) {
    final l = labels(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final timestamp = post.timestamp.toLocal();
    final material = MaterialLocalizations.of(context);
    final when =
        '${material.formatShortDate(timestamp)} · '
        '${material.formatTimeOfDay(TimeOfDay.fromDateTime(timestamp))}';
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width < 500 ? 310 : 460,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Material(
            color: own ? colors.primaryContainer : colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(15),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 9, 13, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 3,
                    children: [
                      Text(
                        post.author,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                        ),
                      ),
                      Text(when, style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 5),
                  SelectableText(post.body),
                  if (own)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        post.isBlocked
                            ? l.needsAttention
                            : post.pending
                            ? l.queued
                            : l.delivered,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: post.isBlocked ? colors.error : colors.primary,
                        ),
                      ),
                    ),
                  if (post.issue case final issue?)
                    Text(
                      l.issueMessage(issue),
                      style: theme.textTheme.labelSmall,
                    ),
                  if (onDiscard != null)
                    TextButton(onPressed: onDiscard, child: Text(l.discard)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
