import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../providers/auth_provider.dart';
import 'primary_button.dart';

enum AuthFormMode {
  login,
  register,
}

class AuthForm extends StatefulWidget {
  const AuthForm({
    super.key,
    required this.mode,
    required this.onSwitchMode,
  });

  final AuthFormMode mode;
  final VoidCallback onSwitchMode;

  @override
  State<AuthForm> createState() => _AuthFormState();
}

class _AuthFormState extends State<AuthForm> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _hidePassword = true;
  bool _hideConfirmation = true;
  bool _hasSubmitted = false;
  bool _isSubmitting = false;

  String? _errorMessage;

  bool get _isRegister => widget.mode == AuthFormMode.register;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();

    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();

    super.dispose();
  }

  String? _validateEmail(String? value) {
    final email = (value ?? '').trim();

    if (email.isEmpty) {
      return 'Please enter your email address.';
    }

    if (email.length > 320 || !AppUtils.isValidEmail(email)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    final password = value ?? '';

    if (password.isEmpty) {
      return 'Please enter your password.';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    return null;
  }

  String? _validateConfirmation(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }

    if (value != _passwordController.text) {
      return 'Passwords do not match.';
    }

    return null;
  }

  void _clearError() {
    if (_errorMessage == null) return;

    setState(() {
      _errorMessage = null;
    });
  }

  void _togglePasswordVisibility() {
    setState(() {
      _hidePassword = !_hidePassword;
    });
  }

  void _toggleConfirmationVisibility() {
    setState(() {
      _hideConfirmation = !_hideConfirmation;
    });
  }

  void _switchMode() {
    final auth = context.read<AuthProvider>();

    if (_isSubmitting || auth.isLoading) return;

    FocusScope.of(context).unfocus();

    auth.clearError();

    setState(() {
      _errorMessage = null;
      _hidePassword = true;
      _hideConfirmation = true;
    });

    widget.onSwitchMode();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();

    if (_isSubmitting || auth.isLoading) return;

    setState(() {
      _hasSubmitted = true;
      _errorMessage = null;
    });

    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) {
      if (_validateEmail(_emailController.text) != null) {
        _emailFocus.requestFocus();
      } else if (_validatePassword(_passwordController.text) != null) {
        _passwordFocus.requestFocus();
      } else if (_isRegister) {
        _confirmFocus.requestFocus();
      }

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSubmitting = true;
      _hidePassword = true;
      _hideConfirmation = true;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final success = _isRegister
          ? await auth.register(
              email: email,
              password: password,
            )
          : await auth.signIn(
              email: email,
              password: password,
            );

      if (!mounted) return;

      if (!success && !auth.isLoggedIn) {
        setState(() {
          _errorMessage =
              auth.errorMessage ?? 'Something went wrong. Please try again.';
        });
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final isLoading = auth.isLoading || _isSubmitting;

    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final animationDuration =
        reduceMotion ? Duration.zero : AppConstants.animationDuration;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxHeight < 600 || keyboardVisible;

            final horizontalPadding = constraints.maxWidth < 360 ? 16.0 : 24.0;

            final verticalPadding = isCompact ? 16.0 : 28.0;

            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - verticalPadding * 2)
                      .clamp(0.0, double.infinity)
                      .toDouble(),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppConstants.maxFormWidth,
                    ),
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        autovalidateMode: _hasSubmitted
                            ? AutovalidateMode.onUserInteraction
                            : AutovalidateMode.disabled,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _AuthBrand(
                              compact: isCompact,
                              duration: animationDuration,
                            ),
                            SizedBox(
                              height: isCompact ? 20 : 32,
                            ),
                            _AuthHeading(
                              isRegister: _isRegister,
                            ),
                            SizedBox(
                              height: isCompact ? 20 : 28,
                            ),
                            _buildEmailField(isLoading),
                            const SizedBox(height: 18),
                            _buildPasswordField(isLoading),
                            if (_isRegister) ...[
                              const SizedBox(height: 18),
                              _buildConfirmationField(
                                isLoading,
                              ),
                            ],
                            const SizedBox(height: 20),
                            AnimatedSwitcher(
                              duration: animationDuration,
                              switchInCurve: Curves.easeOut,
                              switchOutCurve: Curves.easeIn,
                              child: _errorMessage == null
                                  ? const SizedBox.shrink(
                                      key: ValueKey(
                                        'no-auth-error',
                                      ),
                                    )
                                  : Padding(
                                      key: ValueKey(
                                        _errorMessage,
                                      ),
                                      padding: const EdgeInsets.only(
                                        bottom: 16,
                                      ),
                                      child: _AuthErrorBanner(
                                        message: _errorMessage!,
                                        onDismiss: _clearError,
                                      ),
                                    ),
                            ),
                            PrimaryButton(
                              label: _isRegister ? 'Create account' : 'Sign in',
                              icon: _isRegister
                                  ? Icons.person_add_alt_1_rounded
                                  : Icons.arrow_forward_rounded,
                              isLoading: isLoading,
                              onPressed: isLoading ? null : _submit,
                            ),
                            const SizedBox(height: 16),
                            _AuthSwitchLink(
                              isRegister: _isRegister,
                              isLoading: isLoading,
                              onPressed: _switchMode,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmailField(bool isLoading) {
    return TextFormField(
      key: const ValueKey('auth-email-field'),
      controller: _emailController,
      focusNode: _emailFocus,
      enabled: !isLoading,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      textCapitalization: TextCapitalization.none,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [
        AutofillHints.email,
        AutofillHints.username,
      ],
      decoration: const InputDecoration(
        labelText: 'Email address',
        hintText: 'you@example.com',
        prefixIcon: Icon(
          Icons.alternate_email_rounded,
        ),
      ),
      validator: _validateEmail,
      onChanged: (_) => _clearError(),
      onFieldSubmitted: (_) {
        if (!isLoading) {
          _passwordFocus.requestFocus();
        }
      },
    );
  }

  Widget _buildPasswordField(bool isLoading) {
    return TextFormField(
      key: const ValueKey('auth-password-field'),
      controller: _passwordController,
      focusNode: _passwordFocus,
      enabled: !isLoading,
      obscureText: _hidePassword,
      keyboardType: TextInputType.visiblePassword,
      textInputAction:
          _isRegister ? TextInputAction.next : TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: [
        _isRegister ? AutofillHints.newPassword : AutofillHints.password,
      ],
      decoration: InputDecoration(
        labelText: 'Password',
        helperText: _isRegister ? 'At least 6 characters' : null,
        helperMaxLines: 2,
        prefixIcon: const Icon(
          Icons.lock_outline_rounded,
        ),
        suffixIcon: IconButton(
          key: const ValueKey('toggle-password-visibility'),
          tooltip: _hidePassword ? 'Show password' : 'Hide password',
          onPressed: isLoading ? null : _togglePasswordVisibility,
          icon: Icon(
            _hidePassword
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 22,
          ),
        ),
      ),
      validator: _validatePassword,
      onChanged: (_) => _clearError(),
      onFieldSubmitted: (_) {
        if (isLoading) return;

        if (_isRegister) {
          _confirmFocus.requestFocus();
        } else {
          _submit();
        }
      },
    );
  }

  Widget _buildConfirmationField(bool isLoading) {
    return TextFormField(
      key: const ValueKey('auth-confirm-password-field'),
      controller: _confirmController,
      focusNode: _confirmFocus,
      enabled: !isLoading,
      obscureText: _hideConfirmation,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      autocorrect: false,
      enableSuggestions: false,
      autofillHints: const [
        AutofillHints.newPassword,
      ],
      decoration: InputDecoration(
        labelText: 'Confirm password',
        prefixIcon: const Icon(
          Icons.lock_outline_rounded,
        ),
        suffixIcon: IconButton(
          key: const ValueKey(
            'toggle-confirm-password-visibility',
          ),
          tooltip: _hideConfirmation
              ? 'Show confirmation password'
              : 'Hide confirmation password',
          onPressed: isLoading ? null : _toggleConfirmationVisibility,
          icon: Icon(
            _hideConfirmation
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 22,
          ),
        ),
      ),
      validator: _validateConfirmation,
      onChanged: (_) => _clearError(),
      onFieldSubmitted: (_) {
        if (!isLoading) {
          _submit();
        }
      },
    );
  }
}

class _AuthBrand extends StatelessWidget {
  const _AuthBrand({
    required this.compact,
    required this.duration,
  });

  final bool compact;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: duration,
          curve: Curves.easeOutCubic,
          width: compact ? 52 : 72,
          height: compact ? 52 : 72,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                scheme.primary,
                scheme.onPrimaryContainer,
              ],
            ),
            borderRadius: BorderRadius.circular(
              compact ? 16 : 22,
            ),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(
                  alpha: 0.18,
                ),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            Icons.dynamic_feed_rounded,
            color: scheme.onPrimary,
            size: compact ? 28 : 38,
          ),
        ),
        SizedBox(height: compact ? 10 : 16),
        Text(
          AppConstants.appName,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineLarge?.copyWith(
            color: scheme.primary,
            fontSize: compact ? 26 : 32,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
          ),
        ),
      ],
    );
  }
}

class _AuthHeading extends StatelessWidget {
  const _AuthHeading({
    required this.isRegister,
  });

  final bool isRegister;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            isRegister ? 'Create your account' : 'Welcome back',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isRegister
              ? 'Save your favorite stories and read them later.'
              : 'Sign in to catch up on the latest tech news.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}

class _AuthErrorBanner extends StatelessWidget {
  const _AuthErrorBanner({
    required this.message,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: scheme.error.withValues(
              alpha: 0.16,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: scheme.error,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onErrorContainer,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Dismiss error',
              onPressed: onDismiss,
              icon: Icon(
                Icons.close_rounded,
                color: scheme.onErrorContainer,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthSwitchLink extends StatelessWidget {
  const _AuthSwitchLink({
    required this.isRegister,
    required this.isLoading,
    required this.onPressed,
  });

  final bool isRegister;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 2,
      children: [
        Text(
          isRegister ? 'Already have an account?' : "Don't have an account?",
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        TextButton(
          onPressed: isLoading ? null : onPressed,
          child: Text(
            isRegister ? 'Sign in' : 'Create account',
          ),
        ),
      ],
    );
  }
}
