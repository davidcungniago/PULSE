import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulse/features/asset_management/application/asset_list_notifier.dart';
import 'package:pulse/features/monitoring/application/monitoring_notifier.dart';
import 'package:pulse/features/monitoring/application/follow_up.dart';
import 'package:pulse/features/monitoring/data/follow_up_repository.dart';
import 'package:pulse/features/project_management/application/project_list_notifier.dart';
import 'package:pulse/models/asset_model.dart';
import 'package:pulse/models/monitoring_models.dart';
import 'package:pulse/models/project_model.dart';
import 'package:pulse/screens/quick_check_screen.dart';
import 'package:pulse/services/api_client.dart';

import '../features/asset_management/asset_list_screen_test.dart'
    show FakeAssetRepository;
import '../features/project_management/project_list_screen_test.dart'
    show FakeProjectRepository;
import '../support/monitoring_fixture.dart';

void main() {
  testWidgets('pemindaian menonaktifkan tombol lalu menampilkan tindakan IT',
      (tester) async {
    final monitoring = _Monitoring();
    await _open(tester, monitoring);
    expect(find.text('Portal Karyawan'), findsOneWidget);

    await tester.tap(find.text('Pindai sekarang'));
    await tester.pump();
    final pending = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Sedang memindai…'),
    );
    expect(pending.onPressed, isNull);
    expect(monitoring.scanned, ['portal']);

    monitoring.finished.complete();
    await tester.pumpAndSettle();
    expect(find.text('Perlu ditinjau IT'), findsOneWidget);
    expect(find.text('Salin ringkasan untuk IT'), findsOneWidget);
  });

  testWidgets('pemindaian gagal bisa diulang', (tester) async {
    final monitoring = _Monitoring()..fail = true;
    await _open(tester, monitoring);

    await tester.tap(find.text('Pindai sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Pemeriksaan gagal'), findsOneWidget);

    monitoring.fail = false;
    monitoring.finished.complete();
    await tester.tap(find.text('Coba pindai lagi'));
    await tester.pumpAndSettle();
    expect(monitoring.scanned, ['portal', 'portal']);
    expect(find.text('Perlu ditinjau IT'), findsOneWidget);
  });

  testWidgets('hasil tanpa paket mendapat penjelasan tersendiri',
      (tester) async {
    final monitoring = _Monitoring()..noPackages = true;
    monitoring.finished.complete();
    await _open(tester, monitoring);
    await tester.tap(find.text('Pindai sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada paket yang bisa diperiksa'), findsOneWidget);
    expect(find.text('Tidak ada temuan'), findsNothing);
  });

  testWidgets('lapor mengirim aset dan hasil scan yang sedang ditampilkan',
      (tester) async {
    final monitoring = _Monitoring();
    final reports = _Reports();
    monitoring.finished.complete();
    await _open(tester, monitoring, reports: reports);
    await tester.tap(find.text('Pindai sekarang'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Laporkan ke IT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Laporkan ke IT'));
    await tester.pumpAndSettle();
    expect(reports.submitted, [('portal', 'scan-portal')]);
    expect(find.text('Laporan tersimpan. Akun peninjau IT belum diatur.'),
        findsOneWidget);
  });
}

Future<void> _open(WidgetTester tester, _Monitoring monitoring,
    {_Reports? reports}) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      if (reports != null)
        followUpRepositoryProvider.overrideWithValue(reports),
      monitoringRepositoryProvider.overrideWithValue(monitoring),
      projectRepositoryProvider.overrideWithValue(
        FakeProjectRepository()
          ..projects = [
            Project(
              id: 'project',
              name: 'Aplikasi internal',
              description: '',
              createdAt: DateTime.utc(2026),
            ),
          ],
      ),
      assetRepositoryProvider.overrideWithValue(
        FakeAssetRepository()
          ..assets = [
            const Asset(
              id: 'unsupported',
              projectId: 'project',
              name: 'Repositori tidak didukung',
              repositoryUrl: 'https://gitlab.com/demo/internal',
              owner: 'demo',
              repositoryName: 'internal',
              isActive: true,
            ),
            const Asset(
              id: 'portal',
              projectId: 'project',
              name: 'Portal Karyawan',
              repositoryUrl: 'https://github.com/demo/portal',
              owner: 'demo',
              repositoryName: 'portal',
              isActive: true,
            ),
          ],
      ),
    ],
    child: const MaterialApp(home: QuickCheckScreen()),
  ));
  await tester.pumpAndSettle();
}

class _Monitoring extends FakeMonitoringRepository {
  final finished = Completer<void>();
  bool fail = false;
  bool noPackages = false;
  bool hasResult = false;

  @override
  Future<void> scan(String id) async {
    scanned.add(id);
    if (fail) throw StateError('offline');
    await finished.future;
    hasResult = true;
  }

  @override
  Future<ScanDetail?> latest(String id) async {
    if (!hasResult) return null;
    if (noPackages) return ScanDetail.fromJson({'Components': []}, []);
    return ScanDetail.fromJson({
      'Id': 'scan-portal',
      'Components': [
        {
          'Name': 'contoh',
          'Version': '1.0',
          'License': 'Tidak diketahui',
          'HighestSeverity': 'HIGH',
          'Vulnerabilities': [
            {'CveId': 'CVE-UJI'}
          ],
        }
      ],
    }, []);
  }
}

class _Reports extends FollowUpRepository {
  _Reports() : super(ApiClient());

  final submitted = <(String, String)>[];

  @override
  Future<({bool created, bool assigned})> submit(
      String assetId, String scanId) async {
    submitted.add((assetId, scanId));
    return (created: true, assigned: false);
  }
}
