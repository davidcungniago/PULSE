import '../../../services/api_client.dart';
import '../../../services/dashboard_service.dart';
import '../../../services/monitoring_service.dart';
import '../../../models/monitoring_models.dart';
import '../../../models/project_model.dart';
import '../../../models/security_findings.dart';

class MonitoringRepository {
  MonitoringRepository(ApiClient client) : service = MonitoringService(client);
  final MonitoringService service;
  Future<DashboardData> dashboard(String id) => service.dashboard(id);
  Future<ScanDetail?> latest(String id) => service.latest(id);
  Future<List<AlertEntry>> alerts(String id) => service.alerts(id);
  Future<void> scan(String id) => service.scan(id);

  Future<SecurityFindings> securityFindings(List<Project> projects) async {
    final items = <SecurityFinding>[];
    var scannedAssets = 0;
    var unavailableResults = 0;

    for (final project in projects) {
      final DashboardData summary;
      try {
        summary = await dashboard(project.id);
      } catch (_) {
        unavailableResults++;
        continue;
      }
      for (final asset in summary.assets) {
        if (asset.lastScannedAt == null) continue;
        try {
          final detail = await latest(asset.assetId);
          if (detail == null) {
            unavailableResults++;
            continue;
          }
          scannedAssets++;
          for (final component in detail.components) {
            if (component.cveIds.isEmpty) continue;
            items.add(SecurityFinding(
              project: project,
              assetId: asset.assetId,
              assetName: asset.name,
              component: component,
            ));
          }
        } catch (_) {
          unavailableResults++;
        }
      }
    }
    items.sort((a, b) {
      final severity =
          a.component.severity.index.compareTo(b.component.severity.index);
      return severity == 0
          ? a.component.name.compareTo(b.component.name)
          : severity;
    });
    return SecurityFindings(
      projects: List.unmodifiable(projects),
      items: List.unmodifiable(items),
      scannedAssets: scannedAssets,
      unavailableResults: unavailableResults,
    );
  }
}
