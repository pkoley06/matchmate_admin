import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/admin_detail_widgets.dart';
import '../../../core/widgets/admin_image.dart';
import '../../../core/widgets/admin_ui.dart';
import '../../announcements/presentation/widgets/notify_users_dialog.dart';
import '../../chats/presentation/chats_screen.dart';
import '../data/admin_users_api.dart';
import '../domain/admin_user_models.dart';

/// Who has been using the app lately, with a push or a Team message to them.
class ActiveUsersScreen extends ConsumerStatefulWidget {
  const ActiveUsersScreen({super.key});

  @override
  ConsumerState<ActiveUsersScreen> createState() => _ActiveUsersScreenState();
}

class _ActiveUsersScreenState extends ConsumerState<ActiveUsersScreen> {
  int _days = 7;
  List<AdminUserSummary>? _users;

  /// Unticked people are left out of the push / message.
  final _excluded = <String>{};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final days = _days;
    try {
      final users = await ref.read(adminUsersApiProvider).active(days);
      // A slower answer for a period no longer selected is dropped.
      if (mounted && days == _days) setState(() => _users = users);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<AdminUserSummary> get _chosen => [
    for (final u in _users ?? const <AdminUserSummary>[])
      if (!_excluded.contains(u.id)) u,
  ];

  @override
  Widget build(BuildContext context) {
    final users = _users;
    final chosen = _chosen;
    return AdminPage(
      title: 'Active users',
      subtitle: 'Online now or seen recently. Untick anyone to leave them out.',
      scrollable: false,
      actions: [
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: _load,
        ),
        OutlinedButton.icon(
          onPressed: chosen.isEmpty
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => NotifyUsersDialog(users: chosen),
                ),
          icon: const Icon(Icons.notifications_active_outlined, size: 18),
          label: Text('Send notification (${chosen.length})'),
        ),
        FilledButton.icon(
          onPressed: chosen.isEmpty
              ? null
              : () => showDialog<void>(
                  context: context,
                  builder: (_) => ComposeTeamDialog(initialUsers: chosen),
                ),
          icon: const Icon(Icons.chat_rounded, size: 18),
          label: const Text('Team message'),
        ),
      ],
      child: ListView(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 1, label: Text('Last 24 hours')),
                ButtonSegment(value: 7, label: Text('7 days')),
                ButtonSegment(value: 30, label: Text('30 days')),
              ],
              selected: {_days},
              onSelectionChanged: (s) {
                _days = s.first;
                _users = null;
                _excluded.clear();
                _load();
              },
            ),
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[
            AdminErrorBanner(_error!, onRetry: _load),
            const SizedBox(height: 14),
          ],
          if (_loading && users == null)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (users == null || users.isEmpty)
            const AdminEmptyState(
              icon: Icons.bolt_outlined,
              title: 'Nobody in this period',
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  // Ticked: everyone; dash: some; empty: nobody.
                  Checkbox(
                    tristate: true,
                    value: chosen.length == users.length
                        ? true
                        : chosen.isEmpty
                        ? false
                        : null,
                    onChanged: (_) => setState(() {
                      if (chosen.length == users.length) {
                        _excluded.addAll(users.map((u) => u.id));
                      } else {
                        _excluded.clear();
                      }
                    }),
                  ),
                  Expanded(
                    child: Text('${chosen.length} of ${users.length} selected'),
                  ),
                  TextButton(
                    onPressed: chosen.length == users.length
                        ? null
                        : () => setState(_excluded.clear),
                    child: const Text('Select all'),
                  ),
                  TextButton(
                    onPressed: chosen.isEmpty
                        ? null
                        : () => setState(
                            () => _excluded.addAll(users.map((u) => u.id)),
                          ),
                    child: const Text('Unselect all'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (final u in users) ...[
              AdminCard(
                padding: const EdgeInsets.all(12),
                onTap: () => context.go(Routes.user(u.id)),
                child: Row(
                  children: [
                    Checkbox(
                      value: !_excluded.contains(u.id),
                      onChanged: (v) => setState(
                        () => v == true
                            ? _excluded.remove(u.id)
                            : _excluded.add(u.id),
                      ),
                    ),
                    AdminAvatar(url: u.avatarUrl, name: u.fullName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            u.fullName,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            [
                              u.activity?.seenLabel ?? '',
                              u.lastKnownLocality ?? '',
                              u.activity?.usageLabel ?? '',
                            ].where((s) => s.isNotEmpty).join(' · '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    if (u.activity?.pushEnabled == false)
                      const AdminChip('No push', tone: ChipTone.warn),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
