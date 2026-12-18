import '../../../models/date_time_utils.dart';
import '../../../services/api_client.dart';

class CatalogEntry {
  CatalogEntry.fromJson(Map<String, dynamic> json)
      : id = json['Id'] as String,
        name = json['Name'] as String,
        projectId = json['ProjectId'] as String,
        projectName = json['ProjectName'] as String,
        published = json['Published'] as bool,
        lastScannedAt = json['LastScannedAt'] == null
            ? null
            : parseUtcIso8601(json['LastScannedAt'] as String);

  final String id;
  final String name;
  final String projectId;
  final String projectName;
  final bool published;
  final DateTime? lastScannedAt;
}

class ApplicationCatalog {
  ApplicationCatalog.fromJson(Map<String, dynamic> json)
      : canManage = json['CanManage'] as bool,
        canBrowse = json['CanBrowse'] as bool,
        entries = (json['Items'] as List)
            .map((item) => CatalogEntry.fromJson(item as Map<String, dynamic>))
            .toList(growable: false);

  final bool canManage;
  final bool canBrowse;
  final List<CatalogEntry> entries;
}

class CatalogRepository {
  const CatalogRepository(this._client);
  final ApiClient _client;

  Future<ApplicationCatalog> load() async {
    final response =
        await _client.dio.get<Map<String, dynamic>>('/api/catalog');
    return ApplicationCatalog.fromJson(response.data!);
  }

  Future<void> publish(String id, bool published) async {
    await _client.dio
        .put<dynamic>('/api/catalog/$id', data: {'Published': published});
  }
}
