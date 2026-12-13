import 'package:flutter/material.dart';

/// Where a tap on a notification or message button can take someone. The
/// paths are the app's own routes (matchmate_flutter/lib/app/router.dart).
class AppDestination {
  const AppDestination(this.route, this.name, this.button);

  final String route;

  /// Shown to the admin.
  final String name;

  /// Suggested text for a message's button.
  final String button;
}

const appDestinations = [
  AppDestination('/listings/new', 'Create a room', 'Create your room'),
  AppDestination('/home', 'Discover', 'Explore rooms'),
  AppDestination('/listings/my', 'My rooms', 'See my rooms'),
  AppDestination('/listings/liked', 'Liked rooms', 'See liked rooms'),
  AppDestination('/profile', 'My profile', 'Open my profile'),
  AppDestination('/profile/edit', 'Edit profile', 'Update my profile'),
  AppDestination('/profile/strength', 'Lifestyle habits', 'Add my habits'),
  AppDestination('/notifications', 'Notifications', 'Open notifications'),
  AppDestination('/settings', 'Settings', 'Open settings'),
  AppDestination(
    'https://play.google.com/store/apps/details?id=com.mateeazy.app',
    'Play Store (update the app)',
    'Update the app',
  ),
];

const _custom = 'custom';

/// Pick a destination by name, or type a path / https link. The chosen value
/// lives in [controller]; empty means none.
class DestinationField extends StatefulWidget {
  const DestinationField({
    super.key,
    required this.controller,
    required this.label,
    required this.noneName,
    this.onPicked,
  });

  final TextEditingController controller;
  final String label;

  /// What the empty choice is called.
  final String noneName;

  /// A listed destination was chosen (null for none / custom).
  final ValueChanged<AppDestination?>? onPicked;

  @override
  State<DestinationField> createState() => _DestinationFieldState();
}

class _DestinationFieldState extends State<DestinationField> {
  bool _typing = false;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final route = value.text.trim();
        final listed = appDestinations.any((d) => d.route == route);
        final custom = _typing || (route.isNotEmpty && !listed);
        final selected = custom ? _custom : route;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              // Rebuilt when a template changes the value from outside.
              key: ValueKey(selected),
              initialValue: selected,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: widget.label,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(value: '', child: Text(widget.noneName)),
                for (final d in appDestinations)
                  DropdownMenuItem(value: d.route, child: Text(d.name)),
                const DropdownMenuItem(
                  value: _custom,
                  child: Text('Another page or link…'),
                ),
              ],
              onChanged: (v) {
                setState(() => _typing = v == _custom);
                widget.controller.text = v == _custom ? '' : v ?? '';
                widget.onPicked?.call(
                  appDestinations.where((d) => d.route == v).firstOrNull,
                );
              },
            ),
            if (custom) ...[
              const SizedBox(height: 8),
              TextField(
                controller: widget.controller,
                decoration: const InputDecoration(
                  labelText: 'App path or https link',
                  hintText: '/discover/room/<id>  or  https://…',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
