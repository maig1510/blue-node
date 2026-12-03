import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/api_config.dart';
import '../../../data/services/api_client.dart';
import '../../../data/services/api_exception.dart';
import '../../../l10n/l10n.dart';
import '../../../utils/server_url.dart';
import '../../core/api_error_text.dart';

/// Ask for a server address, starting from [current].
///
/// Returns the new address, normalised, or null when the user cancelled.
/// Before it returns one, the address is tried (ApiClient.checkServer); when
/// that fails, the dialog says why and offers to save it anyway - the server
/// may simply be off right now. "Default" fills in the built-in address,
/// which the caller then stores as "no override".
Future<String?> showServerDialog(
  BuildContext context, {
  required String current,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _ServerDialog(current: current),
  );
}

class _ServerDialog extends StatefulWidget {
  const _ServerDialog({required this.current});

  final String current;

  @override
  State<_ServerDialog> createState() => _ServerDialogState();
}

class _ServerDialogState extends State<_ServerDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.current);

  bool _checking = false;

  /// The address that failed the check, and why. Saving that same address
  /// again skips the check; editing the field clears both.
  String? _failedUrl;
  ApiException? _failure;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? get _url => normalizeServerUrl(_controller.text);

  bool get _confirmingFailed => _failure != null && _url == _failedUrl;

  void _useDefault() {
    _controller.text = defaultApiBase;
    _edited();
  }

  void _edited() {
    if (_failure == null) return;
    setState(() {
      _failure = null;
      _failedUrl = null;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final url = _url!;

    if (_confirmingFailed) {
      Navigator.of(context).pop(url);
      return;
    }

    setState(() => _checking = true);
    try {
      await context.read<ApiClient>().checkServer(url);
      if (!mounted) return;
      Navigator.of(context).pop(url);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _failure = e;
        _failedUrl = url;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final failure = _failure;

    return AlertDialog(
      title: Text(l10n.settingsServer),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _controller,
              enabled: !_checking,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                helperText: l10n.settingsServerHelper(defaultApiBase),
                helperMaxLines: 2,
                errorMaxLines: 2,
              ),
              validator: (value) => normalizeServerUrl(value ?? '') == null
                  ? l10n.settingsServerInvalid
                  : null,
              onChanged: (_) => _edited(),
              onFieldSubmitted: (_) => _save(),
            ),
            if (failure != null && _confirmingFailed) ...[
              const SizedBox(height: 16),
              Text(
                l10n.apiError(failure),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _checking ? null : _useDefault,
          child: Text(l10n.settingsServerUseDefault),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _checking ? null : _save,
          child: _checking
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  _confirmingFailed
                      ? l10n.settingsServerSaveAnyway
                      : l10n.commonSave,
                ),
        ),
      ],
    );
  }
}
