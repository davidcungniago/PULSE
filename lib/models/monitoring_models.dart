import 'severity.dart';
import 'date_time_utils.dart';
import 'drift_event_model.dart';

class ComponentEntry {
  ComponentEntry.fromJson(Map<String, dynamic> json)
      : name = json['Name'] as String,
        version = json['Version'] as String,
        license = json['License'] as String,
        severity = switch (json['HighestSeverity']) {
          'CRITICAL' => Severity.critical,
          'HIGH' => Severity.high,
          'MEDIUM' => Severity.medium,
          'LOW' => Severity.low,
          null => Severity.safe,
          _ => Severity.unknown,
        },
        cveIds = (json['Vulnerabilities'] as List)
            .map((v) => v['CveId'] as String)
            .toList();
  final String name, version, license;
  final Severity severity;
  final List<String> cveIds;
}

class DriftEntry {
  DriftEntry.fromJson(Map<String, dynamic> json)
      : name = json['ComponentName'] as String,
        details = json['Details'] as String,
        type = switch (json['Type']) {
          'added' => DriftEventType.added,
          'removed' => DriftEventType.removed,
          _ => DriftEventType.changed,
        };
  final String name, details;
  final DriftEventType type;

  String get label => switch (type) {
        DriftEventType.added => 'Ditambahkan',
        DriftEventType.removed => 'Dihapus',
        DriftEventType.changed => 'Diubah',
      };
}

class ScanDetail {
  ScanDetail.fromJson(Map<String, dynamic> json, List<dynamic> events)
      : id = json['Id'] as String?,
        components = (json['Components'] as List)
            .map((c) => ComponentEntry.fromJson(c as Map<String, dynamic>))
            .toList(),
        drift = events
            .map((e) => DriftEntry.fromJson(e as Map<String, dynamic>))
            .toList();
  final String? id;
  final List<ComponentEntry> components;
  final List<DriftEntry> drift;
}

class AlertEntry {
  AlertEntry.fromJson(Map<String, dynamic> json)
      : type = json['Type'] as String,
        message = json['Message'] as String,
        sentAt = parseUtcIso8601(json['SentAt'] as String),
        deliveryLabel = switch (json['DeliveryStatus']) {
          'SENT' => 'Email terkirim',
          'PENDING' => 'Menunggu pengiriman',
          _ => 'Email gagal terkirim',
        };
  final String type, message, deliveryLabel;
  final DateTime sentAt;
}
