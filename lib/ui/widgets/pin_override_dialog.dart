// Gene - Dec, 30, 2026: offline manager PIN override dialog and POS register lock overlay
import 'package:flutter/services.dart';
import 'package:genexync/core/models/serial_kit_models.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/core/utils/pin_hasher.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

class AuthorizerApproval {
  const AuthorizerApproval({required this.userId, required this.role});

  final String userId;
  final String role;

  static const managerRoles = {
    'owner',
    'admin',
    'warehouse_manager',
    'location_manager',
  };
}

class PinOverrideDialog extends StatefulWidget {
  const PinOverrideDialog({
    super.key,
    required this.workspace,
    required this.reason,
    this.entityType = 'pos_override',
    this.entityId = '',
  });

  final ActiveWorkspace workspace;
  final String reason;
  final String entityType;
  final String entityId;

  static Future<AuthorizerApproval?> requestManagerOverride({
    required BuildContext context,
    required ActiveWorkspace workspace,
    required String reason,
    String entityType = 'pos_override',
    String entityId = '',
  }) {
    return showDialog<AuthorizerApproval>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PinOverrideDialog(
        workspace: workspace,
        reason: reason,
        entityType: entityType,
        entityId: entityId,
      ),
    );
  }

  @override
  State<PinOverrideDialog> createState() => _PinOverrideDialogState();
}

class _PinOverrideDialogState extends State<PinOverrideDialog> {
  static const _uuid = Uuid();
  final _pinCtrl = TextEditingController();
  String? _error;
  bool _verifying = false;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pin = _pinCtrl.text.trim();
    if (!PinHasher.isValidPinFormat(pin)) {
      setState(() => _error = 'Enter a 4 to 8 digit PIN.');
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    try {
      final pins = await widget.workspace.db.serialKitDao.getOrgMemberPins(
        widget.workspace.org.id,
      );
      OrgMemberPin? matched;
      for (final candidate in pins) {
        if (PinHasher.verifyPin(
          pin: pin,
          salt: candidate.pinSalt,
          expectedHash: candidate.pinHashSha256,
        )) {
          matched = candidate;
          if (AuthorizerApproval.managerRoles.contains(candidate.role)) {
            break;
          }
        }
      }

      if (!mounted) return;
      if (matched == null) {
        setState(() => _error = 'Invalid PIN. Try again.');
        return;
      }
      if (!AuthorizerApproval.managerRoles.contains(matched.role)) {
        setState(
          () => _error =
              'Manager role required for override (entered ${matched!.role}).',
        );
        return;
      }

      await widget.workspace.db.serialKitDao.insertLocalAuditLog(
        AuditLogEntry(
          id: _uuid.v7(),
          orgId: widget.workspace.org.id,
          actorUserId: widget.workspace.resolvedCurrentUserId,
          authorizerUserId: matched.userId,
          action: 'manager_override',
          entityType: widget.entityType,
          entityId: widget.entityId,
          summary: widget.reason,
          metadata: {'authorizer_role': matched.role},
          occurredAt: DateTime.now().toUtc(),
        ),
      );

      if (!mounted) return;
      Navigator.of(context)
          .pop(AuthorizerApproval(userId: matched.userId, role: matched.role));
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Manager Override Required'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.reason,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              _NeumorphicPinPad(
                controller: _pinCtrl,
                submitLabel: 'Authorize',
                errorText: _error,
                busy: _verifying,
                onChanged: () {
                  if (_error != null) setState(() => _error = null);
                },
                onSubmit: _submit,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _verifying ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class RegisterLockOverlay extends StatefulWidget {
  const RegisterLockOverlay({
    super.key,
    required this.workspace,
    required this.terminalCode,
    required this.onUnlocked,
  });

  final ActiveWorkspace workspace;
  final String terminalCode;
  final VoidCallback onUnlocked;

  @override
  State<RegisterLockOverlay> createState() => _RegisterLockOverlayState();
}

class _RegisterLockOverlayState extends State<RegisterLockOverlay> {
  static const _uuid = Uuid();
  final _pinCtrl = TextEditingController();
  String? _error;
  bool _verifying = false;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final pin = _pinCtrl.text.trim();
    if (!PinHasher.isValidPinFormat(pin)) {
      setState(() => _error = 'Enter a 4 to 8 digit PIN.');
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });

    try {
      final pins = await widget.workspace.db.serialKitDao.getOrgMemberPins(
        widget.workspace.org.id,
      );
      final currentUser = widget.workspace.resolvedCurrentUserId;
      OrgMemberPin? matched;
      for (final p in pins) {
        final allowed =
            p.userId == currentUser ||
            AuthorizerApproval.managerRoles.contains(p.role);
        if (!allowed) continue;
        if (PinHasher.verifyPin(
          pin: pin,
          salt: p.pinSalt,
          expectedHash: p.pinHashSha256,
        )) {
          matched = p;
          break;
        }
      }

      if (!mounted) return;
      if (matched == null) {
        setState(() => _error = 'Invalid PIN. Try again.');
        return;
      }

      await widget.workspace.db.serialKitDao.insertLocalAuditLog(
        AuditLogEntry(
          id: _uuid.v7(),
          orgId: widget.workspace.org.id,
          actorUserId: matched.userId,
          authorizerUserId: matched.userId != currentUser
              ? matched.userId
              : null,
          action: 'register_unlocked',
          entityType: 'pos_terminal',
          entityId: widget.terminalCode,
          summary: 'Unlocked ${widget.terminalCode} (${matched.role})',
          occurredAt: DateTime.now().toUtc(),
        ),
      );

      if (!mounted) return;
      widget.onUnlocked();
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Positioned.fill(
      child: Material(
        color: theme.scaffoldBackgroundColor.withValues(alpha: 0.96),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: NeumorphicSurface(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Register Locked',
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${widget.terminalCode} · Enter your PIN or a manager PIN to resume. Background sync stays active.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _NeumorphicPinPad(
                      controller: _pinCtrl,
                      submitLabel: 'Unlock',
                      errorText: _error,
                      busy: _verifying,
                      onChanged: () {
                        if (_error != null) setState(() => _error = null);
                      },
                      onSubmit: _unlock,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NeumorphicPinPad extends StatefulWidget {
  const _NeumorphicPinPad({
    required this.controller,
    required this.submitLabel,
    required this.onSubmit,
    required this.onChanged,
    this.errorText,
    this.busy = false,
  });

  final TextEditingController controller;
  final String submitLabel;
  final VoidCallback onSubmit;
  final VoidCallback onChanged;
  final String? errorText;
  final bool busy;

  @override
  State<_NeumorphicPinPad> createState() => _NeumorphicPinPadState();
}

class _NeumorphicPinPadState extends State<_NeumorphicPinPad> {
  void _appendDigit(String d) {
    if (widget.busy || widget.controller.text.length >= 8) return;
    widget.controller.text = '${widget.controller.text}$d';
    widget.onChanged();
    setState(() {});
  }

  void _backspace() {
    if (widget.busy || widget.controller.text.isEmpty) return;
    final txt = widget.controller.text;
    widget.controller.text = txt.substring(0, txt.length - 1);
    widget.onChanged();
    setState(() {});
  }

  void _clear() {
    if (widget.busy) return;
    widget.controller.clear();
    widget.onChanged();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Widget keyBtn(String label, VoidCallback onTap, {Key? key}) {
      return SizedBox(
        width: 84,
        height: 48,
        child: NeumorphicSurface(
          recessed: false,
          borderRadius: AppTheme.controlRadius,
          padding: EdgeInsets.zero,
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(AppTheme.controlRadius),
            onTap: widget.busy ? null : onTap,
            child: Center(
              child: Text(
                label,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('pin-input-field'),
          controller: widget.controller,
          obscureText: true,
          maxLength: 8,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            labelText: 'PIN (4-8 digits)',
            counterText: '',
            errorText: widget.errorText,
          ),
          onChanged: (_) => widget.onChanged(),
          onSubmitted: (_) => widget.onSubmit(),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final d in ['1', '2', '3', '4', '5', '6', '7', '8', '9'])
              keyBtn(d, () => _appendDigit(d), key: ValueKey('pin-key-$d')),
            keyBtn('CLR', _clear, key: const ValueKey('pin-key-clear')),
            keyBtn(
              '0',
              () => _appendDigit('0'),
              key: const ValueKey('pin-key-0'),
            ),
            keyBtn('DEL', _backspace, key: const ValueKey('pin-key-backspace')),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          key: const ValueKey('pin-key-submit'),
          onPressed: widget.busy ? null : widget.onSubmit,
          icon: Icon(
            widget.busy
                ? Icons.hourglass_top_rounded
                : Icons.verified_user_outlined,
            size: 18,
          ),
          label: Text(widget.busy ? 'Checking...' : widget.submitLabel),
        ),
      ],
    );
  }
}
