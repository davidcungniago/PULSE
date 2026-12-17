import 'monitoring_models.dart';
import 'project_model.dart';

class SecurityFinding {
  const SecurityFinding({
    required this.project,
    required this.assetId,
    required this.assetName,
    required this.component,
  });

  final Project project;
  final String assetId;
  final String assetName;
  final ComponentEntry component;
}

class SecurityFindings {
  const SecurityFindings({
    required this.projects,
    required this.items,
    required this.scannedAssets,
    required this.unavailableResults,
  });

  final List<Project> projects;
  final List<SecurityFinding> items;
  final int scannedAssets;
  final int unavailableResults;
}
