class RecordedHitEvent {
  const RecordedHitEvent({
    required this.soundAsset,
    required this.offsetMs,
    this.volume = 1.0,
  });

  final String soundAsset;
  final int offsetMs;
  final double volume;

  Map<String, dynamic> toMixerPayload() => {
    'asset': 'assets/$soundAsset',
    'offsetMs': offsetMs,
    'volume': volume,
  };
}

class RecordedBgSegment {
  const RecordedBgSegment({
    required this.soundAsset,
    required this.startMs,
    required this.endMs,
    this.volume = 0.55,
  });

  final String soundAsset;
  final int startMs;
  final int endMs;
  final double volume;

  Map<String, dynamic> toMixerPayload() => {
    'asset': 'assets/$soundAsset',
    'startMs': startMs,
    'endMs': endMs,
    'volume': volume,
  };
}

class TablaRecordingItem {
  const TablaRecordingItem({
    required this.id,
    required this.title,
    required this.filePath,
    required this.createdAt,
    required this.durationMs,
    required this.sizeBytes,
    required this.hitCount,
    this.backgroundTrackLabel,
  });

  final String id;
  final String title;
  final String filePath;
  final DateTime createdAt;
  final int durationMs;
  final int sizeBytes;
  final int hitCount;
  final String? backgroundTrackLabel;

  String get formattedDuration {
    final totalSeconds = (durationMs / 1000).round().clamp(1, 35999);
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    final kb = sizeBytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(0)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'filePath': filePath,
    'createdAt': createdAt.toIso8601String(),
    'durationMs': durationMs,
    'sizeBytes': sizeBytes,
    'hitCount': hitCount,
    'backgroundTrackLabel': backgroundTrackLabel,
  };

  factory TablaRecordingItem.fromJson(Map<String, dynamic> json) {
    return TablaRecordingItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      filePath: json['filePath'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      hitCount: (json['hitCount'] as num?)?.toInt() ?? 0,
      backgroundTrackLabel: json['backgroundTrackLabel'] as String?,
    );
  }
}
