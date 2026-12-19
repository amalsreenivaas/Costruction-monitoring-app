enum SiteStatus {
  ongoing,
  onHold,
  completed,
}

extension SiteStatusX on SiteStatus {
  String get label {
    switch (this) {
      case SiteStatus.ongoing:
        return 'Ongoing';
      case SiteStatus.onHold:
        return 'On Hold';
      case SiteStatus.completed:
        return 'Completed';
    }
  }
}

class SiteModel {
  final String id;
  final String name;
  final String clientName;
  final String address;
  final DateTime startDate;
  final DateTime expectedCompletionDate;
  final SiteStatus status;
  final String description;
  final String gpsCoordinates;

  const SiteModel({
    required this.id,
    required this.name,
    required this.clientName,
    required this.address,
    required this.startDate,
    required this.expectedCompletionDate,
    required this.status,
    required this.description,
    this.gpsCoordinates = '18.5204° N, 73.8567° E',
  });

  SiteModel copyWith({
    String? id,
    String? name,
    String? clientName,
    String? address,
    DateTime? startDate,
    DateTime? expectedCompletionDate,
    SiteStatus? status,
    String? description,
    String? gpsCoordinates,
  }) {
    return SiteModel(
      id: id ?? this.id,
      name: name ?? this.name,
      clientName: clientName ?? this.clientName,
      address: address ?? this.address,
      startDate: startDate ?? this.startDate,
      expectedCompletionDate:
          expectedCompletionDate ?? this.expectedCompletionDate,
      status: status ?? this.status,
      description: description ?? this.description,
      gpsCoordinates: gpsCoordinates ?? this.gpsCoordinates,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'client_name': clientName,
        'address': address,
        'start_date': startDate.toIso8601String(),
        'expected_completion_date': expectedCompletionDate.toIso8601String(),
        'status': status.name,
        'description': description,
        'gps_coordinates': gpsCoordinates,
      };

  factory SiteModel.fromJson(Map<String, dynamic> json) => SiteModel(
        id: json['id'] as String,
        name: json['name'] as String,
        clientName: json['client_name'] as String,
        address: json['address'] as String,
        startDate: DateTime.parse(json['start_date'] as String),
        expectedCompletionDate:
            DateTime.parse(json['expected_completion_date'] as String),
        status: SiteStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => SiteStatus.ongoing,
        ),
        description: json['description'] as String,
        gpsCoordinates:
            (json['gps_coordinates'] as String?) ?? '18.5204° N, 73.8567° E',
      );
}
