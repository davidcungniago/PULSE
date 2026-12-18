import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pulse/features/monitoring/application/catalog.dart';
import 'package:pulse/features/monitoring/data/catalog_repository.dart';
import 'package:pulse/screens/application_catalog_screen.dart';
import 'package:pulse/services/api_client.dart';

void main() {
  testWidgets('akun IT dapat menerbitkan aplikasi', (tester) async {
    final repo = _Catalog(canManage: true);
    await tester.pumpWidget(ProviderScope(
      overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
      child: const MaterialApp(home: ApplicationCatalogScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(repo.published, isTrue);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue);
  });

  testWidgets('karyawan membuka aplikasi tanpa kontrol penerbitan',
      (tester) async {
    final repo = _Catalog(canManage: false)..published = true;
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const ApplicationCatalogScreen()),
      GoRoute(
        path: '/catalog/:assetId/check',
        builder: (_, state) => Text('Cek ${state.pathParameters['assetId']}'),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [catalogRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNothing);
    await tester.tap(find.text('Portal Karyawan'));
    await tester.pumpAndSettle();
    expect(find.text('Cek portal'), findsOneWidget);
  });
}

class _Catalog extends CatalogRepository {
  _Catalog({required this.canManage}) : super(ApiClient());
  final bool canManage;
  bool published = false;

  @override
  Future<ApplicationCatalog> load() async => ApplicationCatalog.fromJson({
        'CanManage': canManage,
        'CanBrowse': true,
        'Items': [
          {
            'Id': 'portal',
            'Name': 'Portal Karyawan',
            'ProjectId': 'internal',
            'ProjectName': 'Aplikasi perusahaan',
            'Published': published,
            'LastScannedAt': null,
          },
        ],
      });

  @override
  Future<void> publish(String id, bool published) async {
    if (id != 'portal') throw StateError('Aset tidak cocok');
    this.published = published;
  }
}
