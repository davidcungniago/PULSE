import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routes/app_router.dart';
import 'theme/pulse_colors.dart';
import 'theme/pulse_theme.dart';

class PulseApp extends ConsumerWidget {
  const PulseApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Pulse',
      debugShowCheckedModeBanner: false,
      theme: buildPulseTheme(Brightness.light),
      darkTheme: buildPulseTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) {
        final colors = PulseColors.of(context);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colors.bg,
            gradient: RadialGradient(
              center: Alignment.topLeft,
              radius: 1.2,
              colors: [colors.backdropAccent, colors.bg],
            ),
          ),
          child: child,
        );
      },
    );
  }
}
