import '../../../services/api_client.dart';

enum FollowUpStatus {
  fresh('NEW', 'Baru'),
  inProgress('IN_PROGRESS', 'Ditangani'),
  done('DONE', 'Selesai');

  const FollowUpStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  FollowUpStatus? get next => switch (this) {
        FollowUpStatus.fresh => FollowUpStatus.inProgress,
        FollowUpStatus.inProgress => FollowUpStatus.done,
        FollowUpStatus.done => null,
      };
}

class FollowUpReport {
  FollowUpReport.fromJson(Map<String, dynamic> json)
      : id = json['Id'] as String,
        projectName = json['ProjectName'] as String,
        assetName = json['AssetName'] as String,
        status = FollowUpStatus.values
            .firstWhere((status) => status.apiValue == json['Status']),
        canUpdate = json['CanUpdate'] as bool,
        assigned = json['Assigned'] as bool,
        findings = (json['Findings'] as List)
            .map((item) =>
                '${item['Name']}@${item['Version']} · ${item['CveId']}')
            .toList(growable: false);

  final String id;
  final String projectName;
  final String assetName;
  final FollowUpStatus status;
  final bool canUpdate;
  final bool assigned;
  final List<String> findings;
}

class FollowUpRepository {
  const FollowUpRepository(this._client);
  final ApiClient _client;

  Future<List<FollowUpReport>> list() async {
    final response = await _client.dio.get<List<dynamic>>('/api/follow-ups');
    return response.data!
        .map((item) => FollowUpReport.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<({bool created, bool assigned})> submit(
      String assetId, String scanId) async {
    final response = await _client.dio.post<Map<String, dynamic>>(
      '/api/follow-ups',
      data: {'AssetId': assetId, 'ScanId': scanId},
    );
    final data = response.data!;
    return (
      created: data['Created'] as bool,
      assigned: data['Assigned'] as bool
    );
  }

  Future<void> update(String id, FollowUpStatus next) => _client.dio
      .patch<void>('/api/follow-ups/$id', data: {'Status': next.apiValue});

  Future<String> verification(String id) async {
    final response = await _client.dio
        .get<Map<String, dynamic>>('/api/follow-ups/$id/verification');
    final data = response.data!;
    return switch (data['Status']) {
      'WAITING' =>
        'Minta pemilik aplikasi memindai ulang untuk membandingkan hasil.',
      'NO_PACKAGES' =>
        'Pemindaian terbaru tidak memiliki paket yang dapat diperiksa.',
      'STILL_DETECTED' =>
        '${data['Remaining']} temuan dari laporan ini masih terdeteksi.',
      'NOT_DETECTED' =>
        'Temuan dari laporan ini tidak terdeteksi pada paket yang diperiksa ulang.',
      _ => throw const FormatException('Status verifikasi tidak dikenal.'),
    };
  }
}
