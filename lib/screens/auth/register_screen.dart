import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/auth_form.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  void _returnToLogin(BuildContext context) {
    final auth = context.read<AuthProvider>();

    if (auth.isLoading) return;

    FocusScope.of(context).unfocus();

    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    final canLeave = !auth.isLoading || auth.isLoggedIn;

    return PopScope<Object?>(
      canPop: canLeave,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          leading: IconButton(
            tooltip: 'Back to sign in',
            onPressed: auth.isLoading ? null : () => _returnToLogin(context),
            icon: const Icon(
              Icons.arrow_back_rounded,
            ),
          ),
        ),
        body: AuthForm(
          mode: AuthFormMode.register,
          onSwitchMode: () => _returnToLogin(context),
        ),
      ),
    );
  }
}
