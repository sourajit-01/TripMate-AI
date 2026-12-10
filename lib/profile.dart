import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.loginOnly = false});

  final bool loginOnly;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

enum _AuthMode { signIn, register, reset }

class _ProfilePageState extends State<ProfilePage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _city = TextEditingController();
  _AuthMode _mode = _AuthMode.signIn;
  bool _hidden = true;
  bool _loading = false;
  String? _status;
  bool _error = false;

  String _key(User user) => 'tripmate.homeCity.${user.uid}';

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _city.dispose();
    super.dispose();
  }

  void _switch(_AuthMode mode) => setState(() {
    _status = null;
    _error = false;
    _password.clear();
    _mode = mode;
  });

  Future<void> _act(Future<String> Function() action) async {
    setState(() {
      _loading = true;
      _status = null;
      _error = false;
    });
    try {
      final result = await action();
      if (mounted) setState(() => _status = result);
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' => 'Could not sign in with those details.',
        'invalid-email' => 'Enter a valid email address.',
        'email-already-in-use' => 'That email already has an account.',
        'weak-password' => 'Choose a stronger password.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'network-request-failed' => 'Check your internet connection and retry.',
        'operation-not-allowed' => 'Email sign-in is not enabled for this app.',
        _ => 'The account request could not be completed. Please try again.',
      };
      if (mounted) {
        setState(() {
          _status = message;
          _error = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _status = 'Could not complete this request. Please try again.';
          _error = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _submit() {
    if (_loading || !(_form.currentState?.validate() ?? false)) return;
    final auth = FirebaseAuth.instance;
    final email = _email.text.trim();
    final password = _password.text;
    final mode = _mode;
    FocusScope.of(context).unfocus();
    _act(() async {
      switch (mode) {
        case _AuthMode.reset:
          try {
            await auth.sendPasswordResetEmail(email: email);
          } on FirebaseAuthException catch (e) {
            if (e.code != 'user-not-found') rethrow;
          }
          if (mounted) _switch(_AuthMode.signIn);
          return 'If an account exists for that address, a reset email is on its way.';
        case _AuthMode.register:
          final created = await auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
          _password.clear();
          await created.user!.sendEmailVerification();
          return 'Verification email sent. Open the link, then refresh your status.';
        case _AuthMode.signIn:
          await auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          _password.clear();
          return 'Signed in.';
      }
    });
  }

  Future<void> _edit(User user) async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    _name.text = user.displayName ?? '';
    _city.text = prefs.getString(_key(user)) ?? '';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your travel preferences'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _name,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Display name'),
              ),
              TextField(
                controller: _city,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Home city'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.currency_rupee),
                title: Text('Indian rupee (INR)'),
                subtitle: Text('Home city is stored on this device.'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != true ||
        !mounted ||
        FirebaseAuth.instance.currentUser?.uid != user.uid) {
      return;
    }
    await _act(() async {
      await user.updateDisplayName(
        _name.text.trim().isEmpty ? null : _name.text.trim(),
      );
      final stored = await prefs.setString(_key(user), _city.text.trim());
      if (!stored) throw StateError('Preference could not be stored');
      return 'Preferences saved.';
    });
  }

  Future<void> _website() async {
    try {
      if (await launchUrl(
        Uri.https('tripgenius-planner.vercel.app'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Report a failure only if the current screen remains open.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the TripGenius website.')),
      );
    }
  }

  Widget _authForm() {
    final reset = _mode == _AuthMode.reset;
    final title = switch (_mode) {
      _AuthMode.signIn => 'Sign in',
      _AuthMode.register => 'Create account',
      _AuthMode.reset => 'Reset password',
    };
    return AutofillGroup(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              enabled: !_loading,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: (value) =>
                  !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                      .hasMatch(value?.trim() ?? '')
                  ? 'Enter a valid email address.'
                  : null,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              onFieldSubmitted: reset ? (_) => _submit() : null,
            ),
            if (!reset) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                enabled: !_loading,
                obscureText: _hidden,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: [
                  _mode == _AuthMode.register
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Enter your password.';
                  }
                  if (_mode == _AuthMode.register && value.length < 6) {
                    return 'Use at least 6 characters.';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _hidden ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _hidden = !_hidden),
                    icon: Icon(
                      _hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: Text(reset ? 'Send reset email' : title),
            ),
            Wrap(
              children: [
                if (_mode == _AuthMode.signIn) ...[
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => _switch(_AuthMode.register),
                    child: const Text('Create account'),
                  ),
                  TextButton(
                    onPressed: _loading ? null : () => _switch(_AuthMode.reset),
                    child: const Text('Forgot password?'),
                  ),
                ] else
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => _switch(_AuthMode.signIn),
                    child: const Text('Back to sign in'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _guestOption(Widget content) {
    if (!widget.loginOnly) return content;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        content,
        const SizedBox(height: 4),
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).maybePop(),
          child: const Text('Continue on this device'),
        ),
      ],
    );
  }

  Widget _account(User user) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = user.displayName?.trim() ?? '';
    final email = user.email?.trim() ?? '';
    final initialSource = name.isNotEmpty ? name : email;
    final initial = initialSource.isEmpty
        ? null
        : String.fromCharCode(initialSource.runes.first).toUpperCase();
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.secondaryContainer, colors.surfaceContainerLow],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                    child: initial == null
                        ? const Icon(Icons.person_outline_rounded)
                        : Text(initial, style: theme.textTheme.titleLarge),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name.isEmpty ? 'Your account' : name,
                          style: theme.textTheme.titleLarge,
                        ),
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        user.emailVerified
                            ? Icons.verified_outlined
                            : Icons.mail_outline_rounded,
                        size: 17,
                        color: user.emailVerified
                            ? colors.primary
                            : colors.tertiary,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          user.emailVerified
                              ? 'Email verified'
                              : 'Verify email',
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!user.emailVerified) ...[
                Wrap(
                  children: [
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => _act(() async {
                              await user.sendEmailVerification();
                              return 'Verification email sent.';
                            }),
                      child: const Text('Resend email'),
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => _act(() async {
                              await user.reload();
                              return FirebaseAuth
                                          .instance
                                          .currentUser
                                          ?.emailVerified ==
                                      true
                                  ? 'Email verified.'
                                  : 'Email not verified yet.';
                            }),
                      child: const Text('Refresh status'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 22, 4, 9),
    child: Text(
      title,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Widget _navigationCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    IconData trailing = Icons.chevron_right_rounded,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(15, 5, 14, 5),
        leading: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Icon(icon, size: 21, color: colors.onSecondaryContainer),
          ),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Icon(trailing, size: 20),
        onTap: onTap,
      ),
    );
  }

  Widget _buildPage(User? user, bool configured) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        if (widget.loginOnly) ...[
          Icon(Icons.landscape_rounded, size: 48, color: colors.primary),
          const SizedBox(height: 12),
        ],
        Text(
          widget.loginOnly ? 'Welcome to TripMate AI' : 'Your travel space',
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        Text(
          widget.loginOnly
              ? 'Sign in with your email to access your account.'
              : 'Manage your account and travel preferences.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        if (user != null)
          _account(user)
        else
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: !configured
                  ? _guestOption(
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.cloud_off_outlined),
                        title: Text('Account sign-in unavailable'),
                        subtitle: Text(
                          'This build is not linked to Firebase. Offline tools are still available.',
                        ),
                      ),
                    )
                  : widget.loginOnly
                  ? _guestOption(_authForm())
                  : ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.login),
                      trailing: const Icon(Icons.chevron_right),
                      title: const Text('Sign in or create an account'),
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (context) => Scaffold(
                            appBar: AppBar(title: const Text('TripMate AI')),
                            body: const SafeArea(
                              child: ProfilePage(loginOnly: true),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        if (_loading) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(),
        ],
        if (_status != null) ...[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              _status!,
              style: TextStyle(color: _error ? colors.error : colors.primary),
            ),
          ),
        ],
        if (user != null) ...[
          _sectionLabel('Preferences'),
          _navigationCard(
            icon: Icons.tune_rounded,
            title: 'Edit preferences',
            subtitle: 'Display name and home city',
            onTap: _loading ? null : () => _edit(user),
          ),
        ],
        _sectionLabel('Explore online'),
        _navigationCard(
          icon: Icons.language_rounded,
          title: 'TripGenius Website',
          subtitle: 'Explore the global web planner',
          onTap: _website,
          trailing: Icons.open_in_new_rounded,
        ),
        if (user != null) ...[
          const SizedBox(height: 24),
          Divider(color: colors.outlineVariant),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: colors.error),
              onPressed: _loading
                  ? null
                  : () => _act(() async {
                      await FirebaseAuth.instance.signOut();
                      if (mounted) _switch(_AuthMode.signIn);
                      return 'Signed out.';
                    }),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return _buildPage(null, false);
    final auth = FirebaseAuth.instance;
    return StreamBuilder<User?>(
      stream: auth.userChanges(),
      initialData: auth.currentUser,
      builder: (context, snapshot) => _buildPage(snapshot.data, true),
    );
  }
}
