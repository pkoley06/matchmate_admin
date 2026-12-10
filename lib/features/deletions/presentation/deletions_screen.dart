import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/widgets/admin_image.dart';
import '../../../core/widgets/admin_ui.dart';
import '../data/admin_deletions_api.dart';

final pendingDeletionsProvider = FutureProvider.autoDispose
    .family<DeletionPage<PendingDeletion>, int>(
      (ref, page) => ref.watch(adminDeletionsApiProvider).pending(page),
    );

final deletedAccountsProvider = FutureProvider.autoDispose
    .family<DeletionPage<DeletedAccount>, int>(
      (ref, page) => ref.watch(adminDeletionsApiProvider).deleted(page),
    );

String _day(DateTime? date) {
  if (date == null) return '—';
  final d = date.toLocal();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

/// Accounts whose owners asked to delete them (with the days left and an
/// admin "keep" switch), and the accounts already purged.
class DeletionsScreen extends ConsumerStatefulWidget {
  const DeletionsScreen({super.key});

  @override
  ConsumerState<DeletionsScreen> createState() => _DeletionsScreenState();
}

class _DeletionsScreenState extends ConsumerState<DeletionsScreen> {
  bool _showDeleted = false;
  int _page = 0;

  void _refresh() {
    ref.invalidate(pendingDeletionsProvider);
    ref.invalidate(deletedAccountsProvider);
  }

  Future<void> _keep(PendingDeletion account) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _KeepDialog(name: account.fullName),
    );
    if (reason == null) return;
    await _setHold(account, held: true, reason: reason);
  }

  Future<void> _release(PendingDeletion account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Allow deletion?'),
        content: Text(
          '${account.fullName} will be permanently deleted when the grace '
          'period ends, or at the next nightly run (03:00 server time) if it '
          'is already over. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Allow deletion'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _setHold(account, held: false);
  }

  Future<void> _setHold(
    PendingDeletion account, {
    required bool held,
    String? reason,
  }) async {
    String? error;
    try {
      await ref
          .read(adminDeletionsApiProvider)
          .setHold(account.userId, held: held, reason: reason);
    } catch (e) {
      error = e.toString();
    }
    if (!mounted) return;
    ref.invalidate(pendingDeletionsProvider);
    showAdminSnack(
      context,
      error ?? (held ? 'Account will be kept.' : 'Deletion allowed.'),
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AdminPage(
      title: 'Account deletions',
      subtitle: _showDeleted
          ? 'Accounts that were permanently deleted. Personal details are not '
                'kept, as the privacy policy promises.'
          : 'People who asked to delete their account, soonest first. Keep one '
                'only when you have a legal reason to.',
      onRefresh: () async => _refresh(),
      actions: [
        OutlinedButton.icon(
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Refresh'),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar<bool>(
            filters: const [
              AdminFilter(false, 'Waiting'),
              AdminFilter(true, 'Deleted'),
            ],
            selected: _showDeleted,
            onSelected: (value) => setState(() {
              _showDeleted = value;
              _page = 0;
            }),
          ),
          const SizedBox(height: 14),
          if (_showDeleted)
            ..._list(
              ref.watch(deletedAccountsProvider(_page)),
              emptyTitle: 'No account has been deleted yet',
              row: _deletedRow,
            )
          else
            ..._list(
              ref.watch(pendingDeletionsProvider(_page)),
              emptyTitle: 'No account is waiting to be deleted',
              row: _pendingRow,
            ),
        ],
      ),
    );
  }

  List<Widget> _list<T>(
    AsyncValue<DeletionPage<T>> state, {
    required String emptyTitle,
    required Widget Function(T) row,
  }) => state.when(
    loading: () => const [
      Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
    ],
    error: (e, _) => [AdminErrorState(e.toString(), onRetry: _refresh)],
    data: (result) => [
      if (result.content.isEmpty)
        AdminEmptyState(icon: Icons.person_off_outlined, title: emptyTitle),
      for (final item in result.content) ...[
        row(item),
        const SizedBox(height: 10),
      ],
      AdminPager(
        page: _page,
        totalPages: result.totalPages,
        onPage: (p) => setState(() => _page = p),
      ),
    ],
  );

  Widget _pendingRow(PendingDeletion a) {
    final small = Theme.of(context).textTheme.bodySmall;
    final contact = [?a.email, ?a.phoneNumber].join(' · ');
    return AdminCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.go(Routes.user(a.userId)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminAvatar(url: a.avatarUrl, name: a.fullName),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.fullName, style: Theme.of(context).textTheme.titleSmall),
                if (contact.isNotEmpty) Text(contact, style: small),
                const SizedBox(height: 4),
                Text(
                  'Asked ${_day(a.requestedAt)} · '
                  'grace period ends ${_day(a.purgeAt)}',
                  style: small,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    AdminChip(a.remaining(), tone: ChipTone.warn),
                    if (a.held) const AdminChip('Kept', tone: ChipTone.info),
                    if (a.suspended)
                      const AdminChip(
                        'Suspended · not deleted',
                        tone: ChipTone.danger,
                      ),
                  ],
                ),
                if (a.held && a.holdReason != null) ...[
                  const SizedBox(height: 6),
                  Text('Reason: ${a.holdReason}', style: small),
                ],
                const SizedBox(height: 6),
                a.held
                    ? TextButton(
                        onPressed: () => _release(a),
                        child: const Text('Allow deletion'),
                      )
                    : OutlinedButton(
                        onPressed: () => _keep(a),
                        child: const Text('Keep account'),
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _deletedRow(DeletedAccount a) {
    final theme = Theme.of(context);
    return AdminCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Deleted ${_day(a.purgedAt)}',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Asked ${_day(a.requestedAt)} · joined ${_day(a.joinedAt)}'
            '${a.signInMethod == null ? '' : ' · ${a.signInMethod!.toLowerCase()} sign-in'}',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          SelectableText('ID ${a.userId}', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Asks why the account is being kept; pops the reason.
class _KeepDialog extends StatefulWidget {
  const _KeepDialog({required this.name});

  final String name;

  @override
  State<_KeepDialog> createState() => _KeepDialogState();
}

class _KeepDialogState extends State<_KeepDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Keep ${widget.name}?'),
      content: TextField(
        controller: _reason,
        autofocus: true,
        maxLength: 500,
        maxLines: 3,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Legal reason',
          hintText: 'e.g. police request, open complaint reference',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _reason.text.trim().isEmpty
              ? null
              : () => Navigator.of(context).pop(_reason.text.trim()),
          child: const Text('Keep account'),
        ),
      ],
    );
  }
}
