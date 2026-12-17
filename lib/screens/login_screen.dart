import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/auth/application/auth_notifier.dart';
import '../widgets/pulse_auth_layout.dart';
import '../widgets/app_text_field.dart';
import '../widgets/primary_button.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(authProvider.notifier)
        .submit(_email.text, _password.text, register: false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      body: PulseAuthLayout(
        title: 'Masuk ke Pulse',
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: ref.read(authProvider.notifier).validateEmail,
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Kata sandi',
                controller: _password,
                obscureText: true,
                validator: ref.read(authProvider.notifier).validatePassword,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Masuk',
                onPressed: _submit,
                isLoading: auth.isLoading,
              ),
              if (auth.hasError)
                Text('${auth.error}',
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              TextButton(
                onPressed: () => context.go('/register'),
                child: const Text('Belum punya akun? Daftar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
