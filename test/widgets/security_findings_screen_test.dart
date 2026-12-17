import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pulse/features/monitoring/application/monitoring_notifier.dart';
import 'package:pulse/features/project_management/application/project_list_notifier.dart';
import 'package:pulse/models/monitoring_models.dart';
import 'package:pulse/models/project_model.dart';
import 'package:pulse/screens/security_findings_screen.dart';
import 'package:pulse/services/dashboard_service.dart';
import 'package:pulse/widgets/status_badge.dart';

import '../features/project_management/project_list_screen_test.dart'
    show FakeProjectRepository;
import '../support/monitoring_fixture.dart';

void main() {
  testWidgets('temuan diurutkan dan bisa difilter serta dibuka',
      (tester) async {
    final monitoring = _Monitoring();
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const SecurityFindingsScreen()),
      GoRoute(
        path: '/projects/:id/scan-results/:assetId',
        builder: (_, state) => Text('Hasil ${state.pathParameters['assetId']}'),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      _app(monitoring, MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    expect(monitoring.requested, ['b', 'a']);
    final critical = find.text('paket-a@1.0');
    final low = find.text('paket-b@1.0');
    expect(tester.getTopLeft(critical).dy, lessThan(tester.getTopLeft(low).dy));
    expect(find.text('paket-aman@1.0'), findsNothing);

    await tester.tap(find.text('Semua proyek'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proyek B').last);
    await tester.pumpAndSettle();
    expect(critical, findsNothing);
    expect(low, findsOneWidget);

    await tester.tap(find.text('Buka hasil pemindaian'));
    await tester.pumpAndSettle();
    expect(find.text('Hasil b'), findsOneWidget);
  });

  testWidgets('hasil yang gagal dimuat dapat dicoba lagi', (tester) async {
    final monitoring = _Monitoring()..blocked = true;
    await tester.pumpWidget(
      _app(monitoring, const MaterialApp(home: SecurityFindingsScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hasil pemindaian belum dapat dimuat.'), findsOneWidget);
    monitoring.blocked = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('paket-a@1.0'), findsOneWidget);
  });
}

Widget _app(_Monitoring monitoring, Widget child) => ProviderScope(
      overrides: [
        monitoringRepositoryProvider.overrideWithValue(monitoring),
        projectRepositoryProvider.overrideWithValue(
          FakeProjectRepository()
            ..projects = [
              for (final id in ['b', 'a'])
                Project(
                  id: id,
                  name: 'Proyek ${id.toUpperCase()}',
                  description: '',
                  createdAt: DateTime.utc(2026),
                ),
            ],
        ),
      ],
      child: child,
    );

class _Monitoring extends FakeMonitoringRepository {
  bool blocked = false;
  final requested = <String>[];

  @override
  Future<DashboardData> dashboard(String id) async => DashboardData(
        totalAssets: 2,
        totalComponents: 2,
        criticalVulnerabilities: id == 'a' ? 1 : 0,
        assetsWithDrift: 0,
        assets: [
          AssetRiskSummary(
            assetId: id,
            name: 'Repositori $id',
            status: RiskStatus.warning,
            lastScannedAt: DateTime.utc(2026),
          ),
          const AssetRiskSummary(
            assetId: 'belum-dipindai',
            name: 'Aset baru',
            status: RiskStatus.notScanned,
          ),
        ],
      );

  @override
  Future<ScanDetail?> latest(String id) async {
    requested.add(id);
    if (blocked) throw StateError('offline');
    return ScanDetail.fromJson({
      'Components': [
        {
          'Name': 'paket-$id',
          'Version': '1.0',
          'License': 'Tidak diketahui',
          'HighestSeverity': id == 'a' ? 'CRITICAL' : 'LOW',
          'Vulnerabilities': [
            {'CveId': 'CVE-UJI-$id'}
          ],
        },
        {
          'Name': 'paket-aman',
          'Version': '1.0',
          'License': 'Tidak diketahui',
          'HighestSeverity': null,
          'Vulnerabilities': [],
        },
      ],
    }, []);
  }
}
