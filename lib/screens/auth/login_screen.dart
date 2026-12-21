import 'package:flutter/material.dart';

import '../../widgets/auth_form.dart';
import 'register_screen.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void _openRegistration(BuildContext context) {
    FocusScope.of(context).unfocus();

    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        settings: const RouteSettings(
          name: '/register',
        ),
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AuthForm(
        mode: AuthFormMode.login,
        onSwitchMode: () => _openRegistration(context),
      ),
    );
  }
}
