import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/admin_detail_widgets.dart';
import '../../../core/widgets/admin_image.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/destination_field.dart';
import '../../announcements/presentation/widgets/user_selection_dialog.dart';
import '../../users/domain/admin_user_models.dart';
import '../data/admin_chats_api.dart';
import '../domain/admin_chat_models.dart';
import 'welcome_message_dialog.dart';

String _when(DateTime? t) {
  if (t == null) return '';
  final l = t.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(l.day)}/${two(l.month)}/${l.year} ${two(l.hour)}:${two(l.minute)}';
}

/// Every conversation (security log) and the MateEazy Team inbox.
class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  /// Bumped by the refresh button; both lists reload when it changes.
  final _refresh = ValueNotifier<int>(0);

  @override
  void dispose() {
    _refresh.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: AdminPage(
        title: 'Chats',
        subtitle:
            'MateEazy keeps every conversation for security. Open one to read '
            'it, including text a sender later edited or deleted.',
        scrollable: false,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _refresh.value++,
          ),
          OutlinedButton.icon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const WelcomeMessageDialog(),
            ),
            icon: const Icon(Icons.waving_hand_outlined, size: 18),
            label: const Text('Welcome message'),
          ),
          FilledButton.icon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const ComposeTeamDialog(),
            ),
            icon: const Icon(Icons.campaign_rounded),
            label: const Text('Message as MateEazy Team'),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Conversations'),
                Tab(text: 'MateEazy Team'),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: TabBarView(
                children: [
                  _ChatList(team: false, refresh: _refresh),
                  _ChatList(team: true, refresh: _refresh),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatList extends ConsumerStatefulWidget {
  const _ChatList({required this.team, required this.refresh});

  final bool team;
  final ValueNotifier<int> refresh;

  @override
  ConsumerState<_ChatList> createState() => _ChatListState();
}

class _ChatListState extends ConsumerState<_ChatList>
    with AutomaticKeepAliveClientMixin {
  AdminPageOf<AdminChat>? _data;
  String _search = '';
  int _page = 0;
  bool _loading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.refresh.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load({String? search, int? page}) async {
    setState(() {
      _search = search ?? _search;
      _page = page ?? _page;
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(adminChatsApiProvider)
          .list(search: _search, team: widget.team, page: _page);
      if (mounted) setState(() => _data = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(AdminChat chat) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ThreadDialog(chat: chat, team: widget.team),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final data = _data;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        children: [
          AdminSearchField(
            hint: widget.team
                ? 'Search by person'
                : 'Search by either person\'s name',
            initialValue: _search,
            onSubmitted: (v) => _load(search: v, page: 0),
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[
            AdminErrorBanner(_error!, onRetry: _load),
            const SizedBox(height: 14),
          ],
          if (_loading && data == null)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (data == null || data.content.isEmpty)
            AdminEmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: widget.team
                  ? 'No Team conversations yet'
                  : 'No conversations found',
              message: widget.team
                  ? 'Use "Message as MateEazy Team" to start one. Replies land here.'
                  : null,
            )
          else
            for (final chat in data.content) ...[
              _ChatRow(chat: chat, team: widget.team, onTap: () => _open(chat)),
              const SizedBox(height: 8),
            ],
          if (data != null)
            AdminPager(
              page: data.page,
              totalPages: data.totalPages,
              totalElements: data.totalElements,
              onPage: (p) => _load(page: p),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.chat, required this.team, required this.onTap});

  final AdminChat chat;
  final bool team;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final names = team
        ? chat.member.fullName
        : '${chat.userOne.fullName}  ↔  ${chat.userTwo.fullName}';
    return AdminCard(
      onTap: onTap,
      child: Row(
        children: [
          AdminAvatar(
            url: team ? chat.member.avatarUrl : chat.userOne.avatarUrl,
            name: team ? chat.member.fullName : chat.userOne.fullName,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  names,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  chat.lastMessage ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_when(chat.lastMessageAt)),
              if (team && chat.needsReply) ...[
                const SizedBox(height: 4),
                const AdminChip('Needs reply', tone: ChipTone.coral),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// One conversation, oldest message first, with edit / delete history. A Team
/// conversation also has a reply box.
class _ThreadDialog extends ConsumerStatefulWidget {
  const _ThreadDialog({required this.chat, required this.team});

  final AdminChat chat;
  final bool team;

  @override
  ConsumerState<_ThreadDialog> createState() => _ThreadDialogState();
}

class _ThreadDialogState extends ConsumerState<_ThreadDialog> {
  final _reply = TextEditingController();
  // Pages of newest-first messages, page 0 first.
  final _pages = <AdminPageOf<AdminChatMessage>>[];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final first = await ref
          .read(adminChatsApiProvider)
          .messages(widget.chat.id);
      if (mounted) {
        setState(() {
          _pages
            ..clear()
            ..add(first);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _older() async {
    final last = _pages.last;
    if (last.isLast) return;
    final next = await ref
        .read(adminChatsApiProvider)
        .messages(widget.chat.id, page: last.page + 1);
    if (mounted) setState(() => _pages.add(next));
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(adminChatsApiProvider)
          .sendAsTeam(content: text, userIds: [widget.chat.member.id]);
      _reply.clear();
      await _reload();
    } catch (e) {
      if (mounted) showAdminSnack(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chat = widget.chat;
    final messages = [for (final p in _pages) ...p.content].reversed.toList();
    final title = widget.team
        ? 'MateEazy Team  ↔  ${chat.member.fullName}'
        : '${chat.userOne.fullName}  ↔  ${chat.userTwo.fullName}';
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _loading && _pages.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? AdminErrorBanner(_error!, onRetry: _reload)
                    : ListView(
                        children: [
                          if (_pages.isNotEmpty && !_pages.last.isLast)
                            TextButton(
                              onPressed: _older,
                              child: const Text('Load older messages'),
                            ),
                          for (final m in messages) _MessageTile(message: m),
                        ],
                      ),
              ),
              if (widget.team) ...[
                const Divider(height: 24),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _reply,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          hintText: 'Reply as MateEazy Team',
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _sending ? null : _send,
                      child: Text(_sending ? 'Sending…' : 'Send'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageTile extends StatelessWidget {
  const _MessageTile({required this.message});

  final AdminChatMessage message;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final body = switch (m.messageType) {
      'IMAGE' =>
        '[${m.attachmentUrls.length} photo(s)]${m.content.isEmpty ? '' : ' ${m.content}'}',
      'GIF' => '[GIF]',
      'AUDIO' => '[Voice message]',
      _ => m.content,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${m.senderName} · ${_when(m.sentAt)}',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 2),
          Text(body),
          if (m.actionRoute != null)
            Text(
              'Button: ${m.actionLabel} → ${m.actionRoute}',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          for (final r in m.revisions)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                r.kind == 'DELETE'
                    ? 'Deleted by sender ${_when(r.changedAt)}. It said: ${r.content}'
                    : 'Edited ${_when(r.changedAt)}. It said: ${r.content}',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ComposeTeamDialog extends ConsumerStatefulWidget {
  const ComposeTeamDialog({super.key, this.initialUsers = const []});

  /// Pre-chosen recipients; empty starts on "Everyone".
  final List<AdminUserSummary> initialUsers;

  @override
  ConsumerState<ComposeTeamDialog> createState() => ComposeTeamDialogState();
}

class ComposeTeamDialogState extends ConsumerState<ComposeTeamDialog> {
  final _text = TextEditingController();
  final _route = TextEditingController();
  final _button = TextEditingController();
  late bool _everyone = widget.initialUsers.isEmpty;
  late List<AdminUserSummary> _picked = [...widget.initialUsers];
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    _route.dispose();
    _button.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final result = await showDialog<List<AdminUserSummary>>(
      context: context,
      builder: (_) => UserSelectionDialog(initiallySelected: _picked),
    );
    if (result != null && mounted) setState(() => _picked = result);
  }

  /// A ready-made nudge towards listing a room; the admin can edit it.
  void _inviteToList() {
    final create = appDestinations.first;
    setState(() {
      _text.text =
          'Hey! If you are looking for a roommate, create your room with '
          'beautiful photos and videos.';
      _route.text = create.route;
      _button.text = create.button;
    });
  }

  bool get _ready =>
      _text.text.trim().isNotEmpty && (_everyone || _picked.isNotEmpty);

  Future<void> _send() async {
    if (_everyone) {
      final ok = await confirmAdminAction(
        context,
        title: 'Message everyone?',
        message:
            'This goes to every active user as MateEazy Team, with a push '
            'notification. It cannot be unsent.',
        confirmLabel: 'Send to everyone',
      );
      if (!ok) return;
    }
    setState(() => _sending = true);
    try {
      final count = await ref
          .read(adminChatsApiProvider)
          .sendAsTeam(
            content: _text.text.trim(),
            all: _everyone,
            userIds: [for (final u in _picked) u.id],
            actionRoute: _route.text.trim().isEmpty ? null : _route.text.trim(),
            actionLabel: _button.text.trim().isEmpty
                ? null
                : _button.text.trim(),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      showAdminSnack(
        context,
        'Sending to $count ${count == 1 ? 'person' : 'people'}',
      );
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        showAdminSnack(context, e.toString(), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Message as MateEazy Team'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Everyone')),
                  ButtonSegment(value: false, label: Text('Chosen people')),
                ],
                selected: {_everyone},
                onSelectionChanged: (s) => setState(() => _everyone = s.first),
              ),
              if (!_everyone) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pick,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: Text(
                    _picked.isEmpty
                        ? 'Choose people'
                        : '${_picked.length} chosen · change',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ActionChip(
                avatar: const Icon(Icons.add_home_outlined, size: 16),
                label: const Text('Invite to list a room'),
                onPressed: _inviteToList,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _text,
                minLines: 4,
                maxLines: 8,
                maxLength: 2000,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Write your message',
                ),
              ),
              const SizedBox(height: 8),
              DestinationField(
                controller: _route,
                label: 'Button under the message opens',
                noneName: 'No button',
                onPicked: (d) => _button.text = d?.button ?? '',
              ),
              const SizedBox(height: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _route,
                builder: (context, route, _) => route.text.trim().isEmpty
                    ? const SizedBox.shrink()
                    : TextField(
                        controller: _button,
                        maxLength: 40,
                        decoration: const InputDecoration(
                          labelText: 'Button text',
                          hintText: 'Open',
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _ready && !_sending ? _send : null,
          child: Text(_sending ? 'Sending…' : 'Send'),
        ),
      ],
    );
  }
}
