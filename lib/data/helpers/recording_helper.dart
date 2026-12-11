import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../common/constants/app_strings.dart';
import '../../screens/home/model/tabla_recording.dart';
import 'firebase_helper.dart';

abstract class TablaRecordingService {
  Future<List<TablaRecordingItem>> loadRecordings();

  Future<TablaRecordingItem> saveMixedRecording({
    required int durationMs,
    required List<RecordedHitEvent> hits,
    required List<RecordedBgSegment> bgSegments,
    String? backgroundTrackLabel,
  });

  Future<void> deleteRecording(String id);
}

class AndroidTablaRecordingService implements TablaRecordingService {
  AndroidTablaRecordingService({MethodChannel? mixerChannel})
    : _mixerChannel = mixerChannel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.tabla.music/audio_mixer';
  static const String _recordingsPrefsKey = 'tabla_saved_recordings_v1';

  final MethodChannel _mixerChannel;

  @override
  Future<List<TablaRecordingItem>> loadRecordings() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_recordingsPrefsKey) ?? const [];

    final items = <TablaRecordingItem>[];
    for (final entry in rawList) {
      try {
        final decoded = jsonDecode(entry) as Map<String, dynamic>;
        final item = TablaRecordingItem.fromJson(decoded);
        if (item.filePath.isNotEmpty && File(item.filePath).existsSync()) {
          items.add(item);
        }
      } catch (e, stack) {
        unawaited(
          FirebaseTelemetryService.instance.recordError(
            e,
            stack,
            reason: 'Malformed stored recording entry skipped',
          ),
        );
      }
    }

    if (items.length != rawList.length) {
      await _persistList(prefs, items);
    }
    return items;
  }

  @override
  Future<TablaRecordingItem> saveMixedRecording({
    required int durationMs,
    required List<RecordedHitEvent> hits,
    required List<RecordedBgSegment> bgSegments,
    String? backgroundTrackLabel,
  }) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final recordingsDir = Directory('${docsDir.path}/recordings');
    if (!recordingsDir.existsSync()) {
      await recordingsDir.create(recursive: true);
    }

    final now = DateTime.now();
    final id = 'rec_${now.millisecondsSinceEpoch}';
    final outputPath = '${recordingsDir.path}/tabla_$id.wav';

    final response = await _mixerChannel.invokeMapMethod<String, dynamic>(
      'mixRecording',
      {
        'outputPath': outputPath,
        'durationMs': durationMs,
        'hits': hits.map((hit) => hit.toMixerPayload()).toList(),
        'bgSegments': bgSegments.map((seg) => seg.toMixerPayload()).toList(),
      },
    );

    final savedPath = response?['path'] as String? ?? outputPath;
    final mixedDurationMs =
        (response?['durationMs'] as num?)?.toInt() ?? durationMs;
    final sizeBytes = (response?['sizeBytes'] as num?)?.toInt() ??
        (File(savedPath).existsSync() ? File(savedPath).lengthSync() : 0);

    final prefs = await SharedPreferences.getInstance();
    final existing = await loadRecordings();
    final indexNumber = existing.length + 1;
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');

    final item = TablaRecordingItem(
      id: id,
      title: '${AppStrings.recordingNamePrefix} #$indexNumber ($hh:$mm)',
      filePath: savedPath,
      createdAt: now,
      durationMs: mixedDurationMs,
      sizeBytes: sizeBytes,
      hitCount: hits.length,
      backgroundTrackLabel: backgroundTrackLabel,
    );

    final updated = [item, ...existing];
    await _persistList(prefs, updated);
    return item;
  }

  @override
  Future<void> deleteRecording(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = await loadRecordings();
    TablaRecordingItem? target;
    final remaining = <TablaRecordingItem>[];

    for (final item in existing) {
      if (item.id == id) {
        target = item;
      } else {
        remaining.add(item);
      }
    }

    if (target != null) {
      final file = File(target.filePath);
      if (file.existsSync()) {
        await file.delete();
      }
    }

    await _persistList(prefs, remaining);
  }

  Future<void> _persistList(
    SharedPreferences prefs,
    List<TablaRecordingItem> items,
  ) async {
    final encoded = items.map((e) => jsonEncode(e.toJson())).toList();
    await prefs.setStringList(_recordingsPrefsKey, encoded);
  }
}
