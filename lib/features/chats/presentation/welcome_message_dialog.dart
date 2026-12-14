import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/admin_ui.dart';
import '../../../core/widgets/destination_field.dart';
import '../data/admin_chats_api.dart';
import '../domain/admin_chat_models.dart';

const _audiences = {
  'ROOM': 'Needs a room',
  'MATE': 'Wants a flatmate',
  'OTHER': 'Everyone else',
};

/// The message every new user gets from MateEazy Team, one wording per reason
/// for joining. Saved on the server, so no app release is needed.
class WelcomeMessageDialog extends ConsumerStatefulWidget {
  const WelcomeMessageDialog({super.key});

  @override
  ConsumerState<WelcomeMessageDialog> createState() =>
      _WelcomeMessageDialogState();
}

class _WelcomeMessageDialogState extends ConsumerState<WelcomeMessageDialog> {
  final _content = TextEditingController();
  final _route = TextEditingController();
  final _button = TextEditingController();
  List<AdminWelcomeTemplate>? _templates;
  String _role = 'ROOM';
  bool _enabled = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _content.dispose();
    _route.dispose();
    _button.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final templates = await ref.read(adminChatsApiProvider).welcome();
      if (!mounted) return;
      setState(() {
        _templates = templates;
        _show(_role);
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  /// Fills the fields with the saved wording for [role].
  void _show(String role) {
    final t = _templates!.firstWhere((t) => t.role == role);
    _role = role;
    _content.text = t.content;
    _route.text = t.actionRoute ?? '';
    _button.text = t.buttonLabel ?? '';
    _enabled = t.enabled;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(adminChatsApiProvider)
          .saveWelcome(
            AdminWelcomeTemplate(
              role: _role,
              content: _content.text.trim(),
              actionRoute: _route.text.trim(),
              buttonLabel: _button.text.trim(),
              enabled: _enabled,
            ),
          );
      if (!mounted) return;
      setState(() {
        _templates = [
          for (final t in _templates!) t.role == saved.role ? saved : t,
        ];
        _show(saved.role);
        _saving = false;
      });
      showAdminSnack(context, 'Saved “${_audiences[saved.role]}”');
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAdminSnack(context, e.toString(), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _templates != null && _content.text.trim().isNotEmpty;
    return AlertDialog(
      title: const Text('Welcome message'),
      content: SizedBox(
        width: 560,
        child: _templates == null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: _error != null
                    ? Text(_error!)
                    : const Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Sent once, a few minutes after sign-up. Changes apply '
                      'to people who join from now on. Switching audience '
                      'drops unsaved edits.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: [
                        for (final a in _audiences.entries)
                          ButtonSegment(value: a.key, label: Text(a.value)),
                      ],
                      selected: {_role},
                      onSelectionChanged: (s) => setState(() => _show(s.first)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Send this message'),
                      value: _enabled,
                      onChanged: (v) => setState(() => _enabled = v),
                    ),
                    TextField(
                      controller: _content,
                      minLines: 8,
                      maxLines: 14,
                      maxLength: 1900,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Message',
                        helperText: '{name} becomes their first name',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DestinationField(
                      key: ValueKey(_role),
                      controller: _route,
                      label: 'Button under the message opens',
                      noneName: 'No button',
                      onPicked: (d) {
                        if (d != null) _button.text = d.button;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _button,
                      maxLength: 40,
                      decoration: const InputDecoration(
                        labelText: 'Button text',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: ready && !_saving ? _save : null,
          child: Text(_saving ? 'Saving…' : 'Save'),
        ),
      ],
    );
  }
}
