import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../home/main_shell.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthStatus? _previousStatus;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final status = auth.status;

    if (_previousStatus != status && status == AuthStatus.loggedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        final currentStatus = context.read<AuthProvider>().status;

        if (currentStatus == AuthStatus.loggedIn) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
    }

    _previousStatus = status;

    final Widget child = switch (status) {
      AuthStatus.unknown => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      AuthStatus.loggedOut => const LoginScreen(),
      AuthStatus.loggedIn => const _AuthenticatedContent(),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: KeyedSubtree(
        key: ValueKey(status),
        child: child,
      ),
    );
  }
}

class _AuthenticatedContent extends StatelessWidget {
  const _AuthenticatedContent();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        if (auth.profileError != null)
          Material(
            color: scheme.errorContainer,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: scheme.onErrorContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        auth.profileError!,
                        style: TextStyle(
                          color: scheme.onErrorContainer,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: auth.retryProfileCreation,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const Expanded(
          child: MainShell(),
        ),
      ],
    );
  }
}
