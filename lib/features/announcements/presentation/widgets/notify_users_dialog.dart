import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/admin_ui.dart';
import '../../../../core/widgets/destination_field.dart';
import '../../../users/domain/admin_user_models.dart';
import '../../data/admin_announcements_api.dart';
import '../../domain/admin_announcement_models.dart';

/// A push notification to the given people.
class NotifyUsersDialog extends ConsumerStatefulWidget {
  const NotifyUsersDialog({super.key, required this.users});

  final List<AdminUserSummary> users;

  @override
  ConsumerState<NotifyUsersDialog> createState() => _NotifyUsersDialogState();
}

class _NotifyUsersDialogState extends ConsumerState<NotifyUsersDialog> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _route = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _route.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final route = _route.text.trim();
    try {
      await ref
          .read(adminAnnouncementsApiProvider)
          .broadcast(
            AdminAnnouncementBroadcastRequest(
              title: _title.text.trim(),
              body: _body.text.trim(),
              actionRoute: route.isEmpty ? '/home' : route,
              broadcastAll: false,
              userIds: [for (final u in widget.users) u.id],
            ),
          );
      if (!mounted) return;
      showAdminSnack(context, 'Notification sent to ${widget.users.length}');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        showAdminSnack(context, e.toString(), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _title.text.trim().isNotEmpty && _body.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text('Notify ${widget.users.length} people'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 4),
              TextField(
                controller: _title,
                maxLength: 80,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: _body,
                minLines: 2,
                maxLines: 5,
                maxLength: 400,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Message'),
              ),
              const SizedBox(height: 8),
              DestinationField(
                controller: _route,
                label: 'When tapped, open',
                noneName: 'Discover (default)',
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
          onPressed: ready && !_sending ? _send : null,
          child: Text(_sending ? 'Sending…' : 'Send'),
        ),
      ],
    );
  }
}
