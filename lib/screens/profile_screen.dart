import 'package:flutter/material.dart';
import '../widgets/constrained_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/session_store.dart';
import '../features/auth/application/auth_notifier.dart';
import '../widgets/primary_button.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionStoreProvider).user;
    final auth = ref.watch(authProvider);
    return Scaffold(
        appBar: AppBar(title: const Text('Profil')),
        body: ConstrainedPage(
            child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CircleAvatar(
                          radius: 36, child: Icon(Icons.person, size: 36)),
                      const SizedBox(height: 16),
                      Text('Akun Anda',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(user?.email ?? 'Belum masuk',
                          textAlign: TextAlign.center),
                      if (user != null) ...[
                        const SizedBox(height: 16),
                        const Text('ID akun untuk akses katalog',
                            textAlign: TextAlign.center),
                        SelectableText(user.id, textAlign: TextAlign.center),
                      ],
                      const Spacer(),
                      if (auth.hasError)
                        Text('${auth.error}',
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      PrimaryButton(
                          label: 'Keluar',
                          isLoading: auth.isLoading,
                          onPressed: () =>
                              ref.read(authProvider.notifier).logout(),
                          icon: Icons.logout)
                    ]))));
  }
}
