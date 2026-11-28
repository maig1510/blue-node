import 'package:flutter/material.dart';

/// Show a short message at the bottom of the screen.
///
/// Guards against a disposed context itself so callers do not have to repeat
/// the `mounted` dance after every await.
void showMessage(BuildContext context, String message, {bool isError = false}) {
  if (!context.mounted) return;
  final theme = Theme.of(context);

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? theme.colorScheme.error : null,
    ),
  );
}
