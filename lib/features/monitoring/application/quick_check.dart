import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/asset_model.dart';
import '../../../models/monitoring_models.dart';
import '../../asset_management/application/asset_list_notifier.dart';

final quickCheckAssetsProvider =
    Provider.autoDispose.family<AsyncValue<List<Asset>>, String>(
  (ref, projectId) => ref.watch(assetListProvider(projectId)).whenData(
        (assets) => assets
            .where((asset) =>
                asset.isActive &&
                Uri.tryParse(asset.repositoryUrl)?.host == 'github.com')
            .toList(),
      ),
);

class QuickCheckResult {
  QuickCheckResult(ScanDetail scan)
      : checked = scan.components.length,
        affected = scan.components
            .where((component) => component.cveIds.isNotEmpty)
            .length;

  final int checked;
  final int affected;
}
