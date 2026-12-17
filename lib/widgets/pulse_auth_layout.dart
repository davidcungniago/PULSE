import 'package:flutter/material.dart';

import '../theme/pulse_colors.dart';
import '../theme/pulse_dimensions.dart';
import 'constrained_page.dart';
import 'pulse_heartbeat.dart';
import 'pulse_trace.dart';
import 'status_badge.dart';

class PulseAuthLayout extends StatelessWidget {
  const PulseAuthLayout({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = PulseColors.of(context);
    final type = Theme.of(context).textTheme;
    final hero = Card(
      color: colors.surfaceTrace,
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [colors.heroAccent, colors.surfaceTrace],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PulseHeartbeat(color: colors.riskText(RiskStatus.healthy)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Pulse',
                        style: type.displaySmall?.copyWith(fontSize: 48)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Pantau risiko rantai pasok perangkat lunak Anda.'),
              const SizedBox(height: 16),
              const ExcludeSemantics(
                child: PulseTrace(
                  status: RiskStatus.healthy,
                  seed: 1,
                  height: 104,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final form = Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: type.headlineMedium),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >= PulseDimensions.splitBreakpoint;
              return ConstrainedPage(
                maxWidth: wide
                    ? PulseDimensions.workspaceWidth
                    : PulseDimensions.maxWidth,
                child: wide
                    ? Row(
                        children: [
                          Expanded(child: hero),
                          const SizedBox(width: 24),
                          Expanded(child: form),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [hero, const SizedBox(height: 16), form],
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}
