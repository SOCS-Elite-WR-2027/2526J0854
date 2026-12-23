import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import 'home_shell.dart';

enum _AuthMode { login, register }

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.firebaseConfigured,
    required this.themeMode,
    required this.onThemeModeChanged,
    this.setupError,
  });

  final bool firebaseConfigured;
  final String? setupError;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode) onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthUser?>(
      stream: AuthService.instance.authStateChanges,
      builder: (BuildContext context, AsyncSnapshot<AuthUser?> snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Could not verify your sign-in session. Please restart the app.\n\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == null) {
          return AuthScreen(
            firebaseConfigured: firebaseConfigured,
            setupError: setupError,
          );
        }

        return HomeShell(
          themeMode: themeMode,
          onThemeModeChanged: onThemeModeChanged,
          onSignOut: AuthService.instance.signOut,
        );
      },
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.firebaseConfigured,
    this.setupError,
  });

  final bool firebaseConfigured;
  final String? setupError;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final GlobalKey<FormFieldState<String>> _emailFieldKey =
      GlobalKey<FormFieldState<String>>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  _AuthMode _mode = _AuthMode.login;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isBusy = false;

  bool get _usesFirebase => widget.firebaseConfigured;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final String email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email address.';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    if (value.length < 8) return 'Use at least 8 characters.';
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isBusy = true;
    });

    try {
      final String email = _emailController.text.trim();
      final String password = _passwordController.text;
      if (_mode == _AuthMode.register) {
        await AuthService.instance.register(
          email: email,
          password: password,
          username: _usernameController.text.trim(),
        );
      } else {
        await AuthService.instance.signIn(email: email, password: password);
      }
    } on AuthFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Authentication failed. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    if (!(_emailFieldKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isBusy = true;
    });
    try {
      await AuthService.instance.sendPasswordReset(
        _emailController.text.trim(),
      );
      if (mounted) {
        _showMessage(
          'If an account exists for this email, a reset link has been sent.',
        );
      }
    } on AuthFailure catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) {
        _showMessage('Could not send a reset link. Try again later.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    const Color blue = Color(0xFF1769AA);
    const Color green = Color(0xFF16856B);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F8FC),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                elevation: 3,
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: 8),
                      Container(
                        width: 72,
                        height: 72,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: <Color>[blue, green],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          size: 36,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Stocka',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              color: blue,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Emergency supplies, ready when needed.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (!_usesFirebase) ...<Widget>[
                        Card(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              'Offline mode: accounts are created and stored on this device. Add Firebase client configuration to enable cloud sign-in.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      SegmentedButton<_AuthMode>(
                        segments: const <ButtonSegment<_AuthMode>>[
                          ButtonSegment<_AuthMode>(
                            value: _AuthMode.login,
                            label: Text('Login'),
                            icon: Icon(Icons.login),
                          ),
                          ButtonSegment<_AuthMode>(
                            value: _AuthMode.register,
                            label: Text('Register'),
                            icon: Icon(Icons.person_add_alt_1),
                          ),
                        ],
                        selected: <_AuthMode>{_mode},
                        onSelectionChanged: _isBusy
                            ? null
                            : (Set<_AuthMode> selected) {
                                setState(() {
                                  _mode = selected.first;
                                });
                              },
                      ),
                      const SizedBox(height: 20),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: <Widget>[
                            if (_mode == _AuthMode.register) ...<Widget>[
                              TextFormField(
                                key: const Key('auth_username_field'),
                                controller: _usernameController,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                  prefixIcon: Icon(Icons.person_outline),
                                  border: OutlineInputBorder(),
                                ),
                                validator: (String? value) {
                                  final String username = value?.trim() ?? '';
                                  if (username.isEmpty) {
                                    return 'Enter a username.';
                                  }
                                  if (username.length < 2) {
                                    return 'Use at least 2 characters.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                            ],
                            TextFormField(
                              key: const Key('auth_email_field'),
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const <String>[
                                AutofillHints.email,
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Email address',
                                prefixIcon: Icon(Icons.email_outlined),
                                border: OutlineInputBorder(),
                              ),
                              validator: _validateEmail,
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              key: const Key('auth_password_field'),
                              controller: _passwordController,
                              obscureText: !_isPasswordVisible,
                              textInputAction: _mode == _AuthMode.register
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              autofillHints: _mode == _AuthMode.register
                                  ? const <String>[AutofillHints.newPassword]
                                  : const <String>[AutofillHints.password],
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  tooltip: _isPasswordVisible
                                      ? 'Hide password'
                                      : 'Show password',
                                  onPressed: () {
                                    setState(() {
                                      _isPasswordVisible = !_isPasswordVisible;
                                    });
                                  },
                                  icon: Icon(
                                    _isPasswordVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                ),
                              ),
                              validator: _validatePassword,
                            ),
                            if (_mode == _AuthMode.register) ...<Widget>[
                              const SizedBox(height: 14),
                              TextFormField(
                                key: const Key('auth_confirm_password_field'),
                                controller: _confirmPasswordController,
                                obscureText: !_isConfirmPasswordVisible,
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  labelText: 'Confirm password',
                                  prefixIcon: const Icon(
                                    Icons.lock_reset_outlined,
                                  ),
                                  border: const OutlineInputBorder(),
                                  suffixIcon: IconButton(
                                    tooltip: _isConfirmPasswordVisible
                                        ? 'Hide password'
                                        : 'Show password',
                                    onPressed: () {
                                      setState(() {
                                        _isConfirmPasswordVisible =
                                            !_isConfirmPasswordVisible;
                                      });
                                    },
                                    icon: Icon(
                                      _isConfirmPasswordVisible
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                  ),
                                ),
                                validator: (String? value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Confirm your password.';
                                  }
                                  if (value != _passwordController.text) {
                                    return 'Passwords do not match.';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_mode == _AuthMode.login)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isBusy ? null : _sendPasswordReset,
                            child: const Text('Forgot password?'),
                          ),
                        ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _isBusy ? null : _submit,
                        icon: _isBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Icon(
                                _mode == _AuthMode.login
                                    ? Icons.login
                                    : Icons.person_add_alt_1,
                              ),
                        label: Text(
                          _mode == _AuthMode.login ? 'Login' : 'Create account',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: blue,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 17,
                            color: green,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              _usesFirebase
                                  ? 'Secure Firebase email authentication'
                                  : 'Local accounts stored on this device',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: green,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
