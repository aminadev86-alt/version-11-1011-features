import 'package:enjogerere/widget/tv_dialog.dart';
import 'package:flutter/material.dart';

/// No autoplay or countdown: the remote user explicitly chooses the next season.
Future<bool> showSeasonBridge(
  BuildContext context, {
  required String seasonName,
}) async {
  final previousFocus = FocusManager.instance.primaryFocus;
  final play = await showDialog<bool>(
    context: context,
    builder: (context) => TvDialogShell(
      title: const Text('Keep watching', style: TextStyle(color: Colors.white)),
      content: Text(
        '$seasonName is ready.',
        style: const TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Dismiss'),
        ),
        FilledButton(
          autofocus: true,
          onPressed: () => Navigator.pop(context, true),
          child: Text('Play $seasonName'),
        ),
      ],
    ),
  );
  if (previousFocus?.context != null) previousFocus!.requestFocus();
  return play == true;
}
