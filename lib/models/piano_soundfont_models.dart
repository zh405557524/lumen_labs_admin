class PianoSoundfontUploadTicket {
  const PianoSoundfontUploadTicket({
    required this.id,
    required this.uploadUrl,
    required this.method,
    required this.headers,
    required this.expiresAt,
  });

  final int id;
  final String uploadUrl;
  final String method;
  final Map<String, String> headers;
  final DateTime? expiresAt;

  factory PianoSoundfontUploadTicket.fromJson(Map<String, dynamic> json) {
    final rawHeaders = json['headers'];
    return PianoSoundfontUploadTicket(
      id: (json['id'] as num?)?.toInt() ?? 0,
      uploadUrl: json['uploadUrl']?.toString() ?? '',
      method: json['method']?.toString() ?? 'PUT',
      headers: rawHeaders is Map
          ? rawHeaders.map(
              (key, value) => MapEntry(key.toString(), value.toString()),
            )
          : const {},
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? ''),
    );
  }
}

class PianoSoundfontRelease {
  const PianoSoundfontRelease({
    required this.id,
    required this.status,
    required this.filename,
    required this.sizeBytes,
    this.sha256,
    this.failureReason,
    this.uploadExpiresAt,
    this.verifiedAt,
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String status;
  final String filename;
  final int sizeBytes;
  final String? sha256;
  final String? failureReason;
  final DateTime? uploadExpiresAt;
  final DateTime? verifiedAt;
  final DateTime? publishedAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get canPublish => status == 'READY' || status == 'ARCHIVED';
  bool get isPublished => status == 'PUBLISHED';
  bool get isProcessing =>
      const {'UPLOADING', 'VALIDATION_PENDING', 'VALIDATING'}.contains(status);

  factory PianoSoundfontRelease.fromJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        DateTime.tryParse(json[key]?.toString() ?? '');
    return PianoSoundfontRelease(
      id: (json['id'] as num?)?.toInt() ?? 0,
      status: json['status']?.toString() ?? '',
      filename: json['filename']?.toString() ?? '',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      sha256: json['sha256']?.toString(),
      failureReason: json['failureReason']?.toString(),
      uploadExpiresAt: date('uploadExpiresAt'),
      verifiedAt: date('verifiedAt'),
      publishedAt: date('publishedAt'),
      createdAt: date('createdAt'),
      updatedAt: date('updatedAt'),
    );
  }
}
