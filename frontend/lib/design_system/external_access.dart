import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'backend_messages.dart';
import '../l10n/app_localizations.dart';
import 'dialog.dart';
import 'error_text.dart';

/// Local time of day of a request, from the service's Unix seconds.
String _clock(Object? seconds) {
  if (seconds is! int) return '';
  final t = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
  String two(int v) => '$v'.padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}

/// The user's switch for Codex, Claude and other local MCP clients. It never
/// shows a credential: the adapter reads it from a private file.
class ExternalAccessDialog extends StatefulWidget {
  final Future<Map> Function(Map<String, dynamic>) send;
  final ValueChanged<Map> onChanged;
  const ExternalAccessDialog({
    super.key,
    required this.send,
    required this.onChanged,
  });

  @override
  State<ExternalAccessDialog> createState() => _ExternalAccessDialogState();
}

class _ExternalAccessDialogState extends State<ExternalAccessDialog> {
  Map? state;
  String mode = 'read';
  String? problem, copied;
  bool busy = false;
  Timer? poll;

  @override
  void initState() {
    super.initState();
    ask({'action': 'status'}, first: true);
    poll = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!busy) ask({'action': 'status'}, quiet: true);
    });
  }

  @override
  void dispose() {
    poll?.cancel();
    super.dispose();
  }

  Future<void> ask(
    Map<String, dynamic> data, {
    bool first = false,
    bool quiet = false,
  }) async {
    if (!quiet) setState(() => busy = true);
    try {
      final reply = await widget.send(data);
      if (!mounted) return;
      setState(() {
        state = reply;
        problem = null;
        if (first || reply['enabled'] == true) mode = '${reply['mode']}';
      });
      widget.onChanged(reply);
    } catch (e) {
      if (mounted) setState(() => problem = errorText(e));
    } finally {
      if (mounted && !quiet) setState(() => busy = false);
    }
  }

  Future<void> copy(String name, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) setState(() => copied = name);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final on = state?['enabled'] == true;
    final adapter = '${state?['adapter'] ?? ''}';
    final snippets = {
      'Codex · config.toml':
          '[mcp_servers.tape_circuit_lab]\n'
          'command = "/bin/sh"\nargs = ["-c", ${jsonEncode(adapter)}]',
      'Claude · mcpServers': const JsonEncoder.withIndent('  ').convert({
        'mcpServers': {
          'tape_circuit_lab': {
            'command': '/bin/sh',
            'args': ['-c', adapter],
          },
        },
      }),
    };
    final t = TapeTokens.of(context);
    final code = t.value.copyWith(fontFamily: 'Menlo', fontSize: 12);
    // The service keeps the last 20; the column scrolls through all of them.
    final recent = state?['recent'] as List? ?? const [];
    return TapeDialog(
      title: l.accessTitle,
      description: l.accessHelp,
      size: TapeDialogSize.workspace,
      height: 680,
      onClose: () => Navigator.pop(context),
      status: problem != null
          ? TapeStatusIndicator(
              backendText(l.localeName, problem!),
              tone: TapeTone.error,
            )
          : busy
          ? TapeStatusIndicator(l.uiWorking, tone: TapeTone.busy)
          : null,
      side: TapeStack(
        children: [
          TapeSection(
            title: l.accessActivity('${state?['calls'] ?? 0}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (recent.isEmpty)
                  Text(l.accessNoRequests, style: t.description),
                for (final r in recent)
                  Padding(
                    padding: const EdgeInsets.only(bottom: TapeSpace.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '${_clock(r['time'])}  ${r['operation']}  '
                          '${r['status']}  REV ${r['revision']}',
                          style: code,
                        ),
                        if ('${r['detail'] ?? ''}'.isNotEmpty)
                          Text(
                            backendText(l.localeName, '${r['detail']}'),
                            style: t.description,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          TapeSection(
            title: l.accessLimitsTitle,
            child: Text(l.accessLimits, style: t.description),
          ),
        ],
      ),
      actions: [
        TapeSecondaryButton(
          label: l.boardClose,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      children: [
        TapeSection(
          title: l.accessConnection,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(on ? l.accessOn : l.accessOff, style: t.control),
                    const SizedBox(height: 2),
                    Text(
                      on ? '${state!['address']}' : l.accessOffDetail,
                      style: t.description,
                    ),
                  ],
                ),
              ),
              Semantics(
                label: l.accessTitle,
                child: Switch(
                  key: const ValueKey('access-switch'),
                  value: on,
                  onChanged: busy || state == null
                      ? null
                      : (value) => ask(
                          value
                              ? {'action': 'enable', 'mode': mode}
                              : {'action': 'disable'},
                        ),
                ),
              ),
            ],
          ),
        ),
        TapeSection(
          title: l.accessPermission,
          child: TapeGrid(
            column: TapeSize.row,
            columns: 2,
            children: [
              for (final (value, icon, label, detail) in [
                (
                  'read',
                  Icons.visibility_outlined,
                  l.accessRead,
                  l.accessReadDetail,
                ),
                ('edit', Icons.edit_outlined, l.accessEdit, l.accessEditDetail),
              ])
                TapeAnalysisCard(
                  icon: icon,
                  name: label,
                  description: detail,
                  selected: mode == value,
                  onPressed: busy
                      ? null
                      : () {
                          if (value == mode) return;
                          setState(() => mode = value);
                          // A new permission always gets a new credential.
                          if (on) ask({'action': 'enable', 'mode': value});
                        },
                ),
            ],
          ),
        ),
        TapeSection(
          title: l.accessSetup,
          description: l.accessSetupDetail,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, e) in snippets.entries.indexed) ...[
                if (i > 0) const SizedBox(height: TapeSpace.lg),
                Row(
                  children: [
                    Expanded(child: Text(e.key, style: t.label)),
                    TapeSecondaryButton(
                      icon: copied == e.key ? Icons.check : Icons.copy,
                      label: copied == e.key ? l.accessCopied : l.accessCopy,
                      onPressed: adapter.isEmpty
                          ? null
                          : () => copy(e.key, e.value),
                    ),
                  ],
                ),
                const SizedBox(height: TapeSpace.sm),
                Container(
                  padding: const EdgeInsets.all(TapeSpace.md),
                  decoration: BoxDecoration(
                    color: t.field,
                    borderRadius: BorderRadius.circular(TapeRadius.control),
                    border: Border.all(color: t.border),
                  ),
                  child: SelectableText(e.value, style: code),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
