// Gene - Dec, 8, 2026: switch package imports to genexync
import 'package:genexync/core/state/settings_store.dart';
import 'package:genexync/core/state/workspace_session_store.dart';
import 'package:genexync/ui/theme/app_theme.dart';
import 'package:genexync/ui/widgets/formatters.dart';
import 'package:genexync/ui/widgets/genexync_logo.dart';
import 'package:genexync/ui/widgets/neumorphic_surface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart';

// import 'package:gx_sync/core/state/settings_store.dart';
// import 'package:gx_sync/core/state/workspace_session_store.dart';
// import 'package:gx_sync/ui/theme/app_theme.dart';
// import 'package:gx_sync/ui/widgets/neumorphic_surface.dart';

class WorkspaceEntryScreen extends StatefulWidget {
  const WorkspaceEntryScreen({
    super.key,
    required this.sessionStore,
    required this.settingsStore,
  });

  final WorkspaceSessionStore sessionStore;
  final SettingsStore settingsStore;

  @override
  State<WorkspaceEntryScreen> createState() => _WorkspaceEntryScreenState();
}

class _WorkspaceEntryScreenState extends State<WorkspaceEntryScreen> {
  // Gene - Dec, 23, 2026: add form keys and password visibility state for inline validation
  final _authFormKey = GlobalKey<FormState>();
  final _orgFormKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _orgNameCtrl = TextEditingController();
  final _orgSlugCtrl = TextEditingController();
  final _whNameCtrl = TextEditingController(text: 'Main Warehouse');
  // Gene - Dec, 25, 2026: support redeeming an organization invite code from WorkspaceEntryScreen
  final _inviteCodeCtrl = TextEditingController();
  bool _isSignUp = false;
  bool _obscurePassword = true;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? _validateEmail(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return 'Enter your email address.';
    if (!_emailRegex.hasMatch(value)) return 'Enter a valid email address.';
    return null;
  }

  String? _validatePassword(String? raw) {
    final value = raw ?? '';
    if (value.isEmpty) return 'Enter your password.';
    // Gene - Dec, 24, 2026: match supabase/config.toml signup password policy
    if (_isSignUp) {
      final hasLower = RegExp(r'[a-z]').hasMatch(value);
      final hasUpper = RegExp(r'[A-Z]').hasMatch(value);
      final hasDigit = RegExp(r'\d').hasMatch(value);
      if (value.length < 8 || !hasLower || !hasUpper || !hasDigit) {
        return 'Use 8+ chars with upper, lower, and a number.';
      }
    }
    // if (_isSignUp && value.length < 6) {
    //   return 'Password must be at least 6 characters.';
    // }
    return null;
  }

  void _submitAuthForm() {
    if (!(_authFormKey.currentState?.validate() ?? false)) return;
    if (_isSignUp) {
      widget.sessionStore.signUpWithSupabase(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
    } else {
      widget.sessionStore.signInWithSupabase(
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
    }
  }

  void _submitCreateOrgForm() {
    if (!(_orgFormKey.currentState?.validate() ?? false)) return;
    widget.sessionStore.createAndEnterSupabaseOrg(
      name: _orgNameCtrl.text,
      slug: _orgSlugCtrl.text.isEmpty
          ? _slugify(_orgNameCtrl.text)
          : _orgSlugCtrl.text,
      mainWarehouseName: _whNameCtrl.text,
    );
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _orgNameCtrl.dispose();
    _orgSlugCtrl.dispose();
    _whNameCtrl.dispose();
    _inviteCodeCtrl.dispose();
    super.dispose();
  }

  String _slugify(String raw) => raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');

  // Gene - Dec, 23, 2026: validate reset email inline inside the dialog before closing
  Future<void> _openForgotPasswordDialog() async {
    var emailText = _emailCtrl.text.trim();
    String? emailError;
    final sent = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Reset Password'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: TextFormField(
              initialValue: emailText,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              onChanged: (v) {
                emailText = v;
                if (emailError != null) {
                  setDialogState(() => emailError = null);
                }
              },
              decoration: InputDecoration(
                labelText: 'Account Email',
                hintText: 'user@example.com',
                errorText: emailError,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final err = _validateEmail(emailText);
                if (err != null) {
                  setDialogState(() => emailError = err);
                  return;
                }
                Navigator.of(context).pop(true);
              },
              child: const Text('Send Reset Link'),
            ),
          ],
        ),
      ),
    );
    if (sent != true || emailText.trim().isEmpty) return;
    try {
      await widget.sessionStore.sendPasswordReset(emailText.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password reset email sent. Check your inbox.'),
        ),
      );
    } catch (_) {
      // errorMessage signal already surfaces details on the screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Gene - Dec, 8, 2026: rename GxStatusColors to GenexyncStatusColors
    final statusColors = GenexyncStatusColors.of(context);
    // final statusColors = GxStatusColors.of(context);

    return Scaffold(
      appBar: AppBar(
        // Gene - Dec, 8, 2026: show genexync logo and brand name in entry app bar
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GenexyncLogo(size: 26),
            SizedBox(width: 10),
            Text('genexync'),
          ],
        ),
        // title: const Text('gx_sync'),
        actions: [
          SignalBuilder(
            builder: (context) {
              final mode = widget.settingsStore.themeMode.value;
              final nextMode = switch (mode) {
                ThemeMode.system => ThemeMode.light,
                ThemeMode.light => ThemeMode.dark,
                ThemeMode.dark => ThemeMode.system,
              };
              final icon = switch (mode) {
                ThemeMode.system => Icons.brightness_auto_outlined,
                ThemeMode.light => Icons.light_mode_outlined,
                ThemeMode.dark => Icons.dark_mode_outlined,
              };
              return IconButton(
                tooltip: 'Switch theme (${mode.name})',
                icon: Icon(icon),
                onPressed: () => widget.settingsStore.setThemeMode(nextMode),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SignalBuilder(
              builder: (context) {
                final loading = widget.sessionStore.isLoading.value;
                final err = widget.sessionStore.errorMessage.value;
                final isAuthed = widget.sessionStore.isAuthenticated.value;
                final orgs = widget.sessionStore.availableOrgs.value;
                final cloudReady = widget.sessionStore.isSupabaseConfigured;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    NeumorphicSurface(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              // Gene - Dec, 8, 2026: replace placeholder icon box with GenexyncLogo
                              const GenexyncLogo(size: 46),
                              // Container(
                              //   padding: const EdgeInsets.all(10),
                              //   decoration: BoxDecoration(
                              //     color: scheme.primary.withValues(alpha: 0.12),
                              //     borderRadius: BorderRadius.circular(12),
                              //   ),
                              //   child: Icon(
                              //     Icons.account_tree_outlined,
                              //     color: scheme.primary,
                              //     size: 24,
                              //   ),
                              // ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Gene - Dec, 8, 2026: rename hero title to genexync Inventory
                                    Text(
                                      'genexync Inventory',
                                      style: theme.textTheme.titleLarge,
                                    ),
                                    // Text(
                                    //   'gx_sync Inventory',
                                    //   style: theme.textTheme.titleLarge,
                                    // ),
                                    Text(
                                      'Multi-warehouse, location & hybrid POS core',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              // Gene - Dec, 8, 2026: rename GxStatusBadge to GenexyncStatusBadge
                              GenexyncStatusBadge(
                                label: cloudReady
                                    ? 'Supabase Cloud Linked'
                                    : 'Local Sandbox Ready',
                                color: cloudReady
                                    ? statusColors.synced
                                    : scheme.primary,
                              ),
                              GenexyncStatusBadge(
                                label:
                                    widget
                                        .settingsStore
                                        .offlineModeEnabled
                                        .value
                                    ? 'Offline Mode ON'
                                    : 'Online-Only Default',
                                color:
                                    widget
                                        .settingsStore
                                        .offlineModeEnabled
                                        .value
                                    ? statusColors.warning
                                    : scheme.onSurfaceVariant,
                              ),
                              // GxStatusBadge(
                              //   label: cloudReady
                              //       ? 'Supabase Cloud Linked'
                              //       : 'Local Sandbox Ready',
                              //   color: cloudReady
                              //       ? statusColors.synced
                              //       : scheme.primary,
                              // ),
                              // GxStatusBadge(
                              //   label: widget.settingsStore.offlineModeEnabled
                              //           .value
                              //       ? 'Offline Mode ON'
                              //       : 'Online-Only Default',
                              //   color: widget.settingsStore.offlineModeEnabled
                              //           .value
                              //       ? statusColors.warning
                              //       : scheme.onSurfaceVariant,
                              // ),
                            ],
                          ),
                          if (err != null) ...[
                            const SizedBox(height: 14),
                            // Gene - Dec, 23, 2026: announce auth errors as live region and strip raw prefixes
                            Semantics(
                              container: true,
                              liveRegion: true,
                              child: NeumorphicSurface(
                                recessed: true,
                                borderRadius: AppTheme.controlRadius,
                                borderColor: statusColors.critical.withValues(
                                  alpha: 0.4,
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  GxFormatters.friendlyError(err),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: statusColors.critical,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          if (cloudReady && !isAuthed) ...[
                            Form(
                              key: _authFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    _isSignUp
                                        ? 'Create Supabase Account'
                                        : 'Sign In to Supabase Cloud',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    key: const ValueKey('auth-email-field'),
                                    controller: _emailCtrl,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    validator: _validateEmail,
                                    decoration: const InputDecoration(
                                      labelText: 'Email',
                                      prefixIcon: Icon(
                                        Icons.email_outlined,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    key: const ValueKey('auth-password-field'),
                                    controller: _passwordCtrl,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: [
                                      _isSignUp
                                          ? AutofillHints.newPassword
                                          : AutofillHints.password,
                                    ],
                                    validator: _validatePassword,
                                    onFieldSubmitted: (_) {
                                      if (!loading) _submitAuthForm();
                                    },
                                    decoration: InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                        size: 18,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          size: 18,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      FilledButton(
                                        key: const ValueKey('auth-submit-btn'),
                                        onPressed: loading
                                            ? null
                                            : _submitAuthForm,
                                        child: Text(
                                          loading
                                              ? 'Working...'
                                              : (_isSignUp
                                                    ? 'Sign Up'
                                                    : 'Sign In'),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: loading
                                            ? null
                                            : () => setState(
                                                () => _isSignUp = !_isSignUp,
                                              ),
                                        child: Text(
                                          _isSignUp
                                              ? 'Have account?'
                                              : 'Register',
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!_isSignUp)
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton(
                                        onPressed: loading
                                            ? null
                                            : _openForgotPasswordDialog,
                                        child: const Text('Forgot password?'),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const Divider(height: 28),
                          ] else if (cloudReady && isAuthed) ...[
                            Text(
                              'Signed in as ${widget.sessionStore.userEmail.value ?? ''}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (orgs.isNotEmpty) ...[
                              Text(
                                'Select Organization',
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              for (final org in orgs)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: NeumorphicSurface(
                                    recessed: true,
                                    borderRadius: AppTheme.controlRadius,
                                    padding: EdgeInsets.zero,
                                    child: ListTile(
                                      title: Text(org.name),
                                      subtitle: Text(
                                        '${org.slug} · ${org.role}',
                                      ),
                                      trailing: const Icon(
                                        Icons.arrow_forward_ios,
                                        size: 14,
                                      ),
                                      onTap: loading
                                          ? null
                                          : () => widget.sessionStore
                                                .enterSupabaseOrg(org),
                                    ),
                                  ),
                                ),
                              const Divider(height: 22),
                            ],
                            // Gene - Dec, 23, 2026: wrap create-org inputs in Form and button row in Wrap
                            Form(
                              key: _orgFormKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Create New Organization',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _orgNameCtrl,
                                    textInputAction: TextInputAction.next,
                                    validator: (v) => (v ?? '').trim().isEmpty
                                        ? 'Organization name is required.'
                                        : null,
                                    decoration: const InputDecoration(
                                      labelText: 'Organization Name',
                                      hintText: 'Acme Retail Group',
                                    ),
                                    onChanged: (v) {
                                      _orgSlugCtrl.text = _slugify(v);
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _orgSlugCtrl,
                                    textInputAction: TextInputAction.next,
                                    validator: (v) {
                                      final slug = (v ?? '').trim();
                                      if (slug.isEmpty) {
                                        return 'Slug is required.';
                                      }
                                      if (!RegExp(r'^[a-z0-9-]+$')
                                          .hasMatch(slug)) {
                                        return 'Use lowercase letters, numbers, and hyphens.';
                                      }
                                      return null;
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Slug',
                                      hintText: 'acme-retail',
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextFormField(
                                    controller: _whNameCtrl,
                                    textInputAction: TextInputAction.done,
                                    validator: (v) => (v ?? '').trim().isEmpty
                                        ? 'Initial warehouse name is required.'
                                        : null,
                                    onFieldSubmitted: (_) {
                                      if (!loading) _submitCreateOrgForm();
                                    },
                                    decoration: const InputDecoration(
                                      labelText: 'Initial Main Warehouse Name',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      FilledButton(
                                        onPressed: loading
                                            ? null
                                            : _submitCreateOrgForm,
                                        child: const Text('Create & Open'),
                                      ),
                                      TextButton(
                                        onPressed: widget.sessionStore.signOut,
                                        child: const Text('Sign Out'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 22),
                            Text(
                              'Join With Invite Code',
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    key: const ValueKey('entry-invite-code'),
                                    controller: _inviteCodeCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Invite Code',
                                      hintText: 'GX-XXXX-XXXX',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: loading
                                      ? null
                                      : () async {
                                          final code = _inviteCodeCtrl.text
                                              .trim();
                                          if (code.isEmpty) return;
                                          try {
                                            await widget.sessionStore
                                                .acceptSupabaseInvitation(code);
                                          } catch (_) {}
                                        },
                                  child: const Text('Join'),
                                ),
                              ],
                            ),
                            const Divider(height: 28),
                          ],
                          SizedBox(
                            width: double.infinity,
                            child: cloudReady
                                ? OutlinedButton.icon(
                                    onPressed: loading
                                        ? null
                                        : () => widget.sessionStore
                                              .enterDemoWorkspace(),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: const Text(
                                      'Open Local Demo Workspace',
                                    ),
                                  )
                                : FilledButton.icon(
                                    onPressed: loading
                                        ? null
                                        : () => widget.sessionStore
                                              .enterDemoWorkspace(),
                                    icon: const Icon(Icons.play_arrow_rounded),
                                    label: Text(
                                      loading
                                          ? 'Loading Demo Workspace...'
                                          : 'Open Local Demo Workspace',
                                    ),
                                  ),
                          ),
                          if (!cloudReady) ...[
                            const SizedBox(height: 10),
                            Text(
                              'Tip: pass --dart-define=SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY to sign in to Supabase Cloud.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
