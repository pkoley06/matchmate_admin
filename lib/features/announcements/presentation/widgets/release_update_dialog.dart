import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/admin_ui.dart';
import '../../../branding/data/admin_branding_api.dart';
import '../../../branding/domain/admin_branding_models.dart';
import '../../data/admin_announcements_api.dart';
import '../../domain/admin_announcement_models.dart';

/// An app that is this many builds behind must update even when the newest
/// release is optional.
const _alwaysRequiredGap = 10;

/// The oldest build that may skip a release of [latest].
int minSupportedFor({
  required int latest,
  required bool required,
  required int current,
}) {
  if (required) return latest;
  final floor = math.max(1, latest - _alwaysRequiredGap + 1);
  // An earlier required release still counts.
  return current < latest ? math.max(floor, current) : floor;
}

/// Tells the apps a new build is out, as a required or an optional update.
class ReleaseUpdateDialog extends ConsumerStatefulWidget {
  const ReleaseUpdateDialog({super.key});

  @override
  ConsumerState<ReleaseUpdateDialog> createState() =>
      _ReleaseUpdateDialogState();
}

class _ReleaseUpdateDialogState extends ConsumerState<ReleaseUpdateDialog> {
  final _build = TextEditingController();
  final _notes = TextEditingController();
  AdminBrandingConfig? _config;
  bool _required = false;
  bool _notify = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _build.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final config = await ref.read(adminBrandingApiProvider).getBranding();
      if (!mounted) return;
      setState(() {
        _config = config;
        _build.text = '${config.latestBuildNumber}';
        _notes.text = config.releaseNotes ?? '';
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _save() async {
    final config = _config!;
    final latest = int.tryParse(_build.text.trim());
    if (latest == null || latest < 1) return;
    setState(() => _saving = true);
    final notes = _notes.text.trim();
    try {
      await ref
          .read(adminBrandingApiProvider)
          .updateBranding(
            AdminBrandingUpdateRequest(
              appName: config.appName,
              primaryColor: config.primaryColor,
              latestBuildNumber: latest,
              minSupportedBuildNumber: minSupportedFor(
                latest: latest,
                required: _required,
                current: config.minSupportedBuildNumber,
              ),
              releaseNotes: notes,
            ),
          );
      if (_notify) {
        await ref
            .read(adminAnnouncementsApiProvider)
            .broadcast(
              AdminAnnouncementBroadcastRequest(
                title: _required ? 'Update required' : 'A new update is here',
                body: notes.isEmpty
                    ? 'Update MateEazy to get the latest features and fixes.'
                    : notes,
                actionRoute: 'https://play.google.com/store/apps/details?id=com.mateeazy.app',
                type: 'APP_UPDATE',
              ),
            );
      }
      if (!mounted) return;
      showAdminSnack(context, 'Update released to the apps');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showAdminSnack(context, e.toString(), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _config != null && int.tryParse(_build.text.trim()) != null;
    return AlertDialog(
      title: const Text('Release an app update'),
      content: SizedBox(
        width: 480,
        child: _config == null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: _error != null
                    ? Text(_error!)
                    : const Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    TextField(
                      controller: _build,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Newest version code on Play',
                        helperText:
                            'From Play Console or the release run, e.g. 121 '
                            '(not 1.1.12)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Now: newest ${_config!.latestBuildNumber}, required below '
                      '${_config!.minSupportedBuildNumber}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Optional')),
                        ButtonSegment(value: true, label: Text('Required')),
                      ],
                      selected: {_required},
                      onSelectionChanged: (s) =>
                          setState(() => _required = s.first),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _required
                          ? 'Everyone below this build must update to keep '
                                'using the app.'
                          : 'People can choose "later". Anyone '
                                '$_alwaysRequiredGap or more builds behind '
                                'must still update.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _notes,
                      minLines: 2,
                      maxLines: 5,
                      decoration: const InputDecoration(
                        labelText: "What's new",
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _notify,
                      onChanged: (v) => setState(() => _notify = v ?? false),
                      title: const Text('Also send everyone a notification'),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: ready && !_saving ? _save : null,
          child: Text(_saving ? 'Saving…' : 'Release'),
        ),
      ],
    );
  }
}
