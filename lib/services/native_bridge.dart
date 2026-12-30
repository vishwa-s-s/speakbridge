import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/speakbridge_models.dart';

class NativeBridge {
  static const MethodChannel _channel =
      MethodChannel('com.speakbridge.app.speakbridge/native');
  static const EventChannel _events =
      EventChannel('com.speakbridge.app.speakbridge/events');

  final bool inMemoryFallback;
  final Map<String, String> _memSettings = {};
  final List<CompletedLesson> _memLessons = [];
  final Set<String> _memFavorites = {};
  final List<PracticeEntry> _memHistory = [];

  Stream<Map<Object?, Object?>>? _eventStream;

  NativeBridge({this.inMemoryFallback = false});

  Stream<Map<Object?, Object?>> get events {
    if (inMemoryFallback || kIsWeb) {
      return const Stream.empty();
    }
    _eventStream ??= _events
        .receiveBroadcastStream()
        .where((e) => e is Map)
        .map((e) => e as Map<Object?, Object?>)
        .handleError((_) {});
    return _eventStream!;
  }

  Future<DeviceCapabilities> getCapabilities() async {
    if (inMemoryFallback) return const DeviceCapabilities();
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>('getCapabilities');
      return map == null ? const DeviceCapabilities() : DeviceCapabilities.fromMap(map);
    } on MissingPluginException {
      return const DeviceCapabilities();
    } catch (_) {
      return const DeviceCapabilities();
    }
  }

  Future<bool> hasMicPermission() async {
    if (inMemoryFallback) return false;
    try {
      return await _channel.invokeMethod<bool>('hasMicPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestMicPermission() async {
    if (inMemoryFallback) return false;
    try {
      return await _channel.invokeMethod<bool>('requestMicPermission') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, Object?>> speak({
    required String text,
    String lang = 'en-IN',
    double rate = 0.9,
    double pitch = 1.0,
  }) async {
    if (inMemoryFallback) {
      return {'ok': false, 'reason': 'unavailable_in_test'};
    }
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>('speak', {
        'text': text,
        'lang': lang,
        'rate': rate,
        'pitch': pitch,
      });
      if (res == null) return {'ok': false};
      return res.map((k, v) => MapEntry(k.toString(), v));
    } catch (e) {
      return {'ok': false, 'message': e.toString()};
    }
  }

  Future<void> stopSpeaking() async {
    if (inMemoryFallback) return;
    try {
      await _channel.invokeMethod<bool>('stopSpeaking');
    } catch (_) {}
  }

  Future<Map<String, Object?>> startListening({String lang = 'en-IN'}) async {
    if (inMemoryFallback) {
      return {'ok': false, 'reason': 'unavailable_in_test'};
    }
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>(
        'startListening',
        {'lang': lang},
      );
      if (res == null) return {'ok': false};
      return res.map((k, v) => MapEntry(k.toString(), v));
    } catch (e) {
      return {'ok': false, 'message': e.toString()};
    }
  }

  Future<void> stopListening() async {
    if (inMemoryFallback) return;
    try {
      await _channel.invokeMethod<bool>('stopListening');
    } catch (_) {}
  }

  Future<void> openTtsInstallSettings() async {
    if (inMemoryFallback) return;
    try {
      await _channel.invokeMethod('openTtsInstallSettings');
    } catch (_) {}
  }

  Future<void> openTtsSettings() async {
    if (inMemoryFallback) return;
    try {
      await _channel.invokeMethod('openTtsSettings');
    } catch (_) {}
  }

  Future<void> openVoiceInputSettings() async {
    if (inMemoryFallback) return;
    try {
      await _channel.invokeMethod('openVoiceInputSettings');
    } catch (_) {}
  }

  Future<void> openAppSettings() async {
    if (inMemoryFallback) return;
    try {
      await _channel.invokeMethod('openAppSettings');
    } catch (_) {}
  }

  // Optional private local recordings
  Future<Map<String, Object?>> startRecording() async {
    if (inMemoryFallback) return {'ok': false};
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>('startRecording');
      return res?.map((k, v) => MapEntry(k.toString(), v)) ?? {'ok': false};
    } catch (e) {
      return {'ok': false, 'message': e.toString()};
    }
  }

  Future<Map<String, Object?>> stopRecording() async {
    if (inMemoryFallback) return {'ok': false};
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>('stopRecording');
      return res?.map((k, v) => MapEntry(k.toString(), v)) ?? {'ok': false};
    } catch (e) {
      return {'ok': false, 'message': e.toString()};
    }
  }

  Future<Map<String, Object?>> playLastRecording() async {
    if (inMemoryFallback) return {'ok': false};
    try {
      final res = await _channel.invokeMethod<Map<Object?, Object?>>('playLastRecording');
      return res?.map((k, v) => MapEntry(k.toString(), v)) ?? {'ok': false};
    } catch (e) {
      return {'ok': false, 'message': e.toString()};
    }
  }

  Future<void> stopPlayback() async {
    if (inMemoryFallback) return;
    try {
      await _channel.invokeMethod('stopPlayback');
    } catch (_) {}
  }

  Future<int> deleteRecordings() async {
    if (inMemoryFallback) return 0;
    try {
      return await _channel.invokeMethod<int>('deleteRecordings') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  // Local SQLite persistence
  Future<Map<String, String>> getAllSettings() async {
    if (inMemoryFallback) return Map.of(_memSettings);
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>('dbGetAllSettings');
      if (map == null) return {};
      return map.map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return {};
    }
  }

  Future<void> setSetting(String key, String value) async {
    if (inMemoryFallback) {
      _memSettings[key] = value;
      return;
    }
    try {
      await _channel.invokeMethod('dbSetSetting', {'key': key, 'value': value});
    } catch (_) {}
  }

  Future<List<CompletedLesson>> getCompletedLessons() async {
    if (inMemoryFallback) return List.of(_memLessons);
    try {
      final list = await _channel.invokeMethod<List<Object?>>('dbGetCompletedLessons');
      if (list == null) return [];
      return list
          .whereType<Map<Object?, Object?>>()
          .map(CompletedLesson.fromMap)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> markLessonCompleted(String lessonId, double score) async {
    if (inMemoryFallback) {
      _memLessons.removeWhere((e) => e.lessonId == lessonId);
      _memLessons.add(CompletedLesson(
        lessonId: lessonId,
        completedAt: DateTime.now().millisecondsSinceEpoch,
        bestScore: score,
        attempts: 1,
      ));
      return;
    }
    try {
      await _channel.invokeMethod('dbMarkLessonCompleted', {
        'lessonId': lessonId,
        'score': score,
      });
    } catch (_) {}
  }

  Future<Set<String>> getFavoriteWordIds() async {
    if (inMemoryFallback) return Set.of(_memFavorites);
    try {
      final list = await _channel.invokeMethod<List<Object?>>('dbGetFavoriteWords');
      if (list == null) return {};
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }

  Future<void> setFavoriteWord(String wordId, bool isFavorite) async {
    if (inMemoryFallback) {
      if (isFavorite) {
        _memFavorites.add(wordId);
      } else {
        _memFavorites.remove(wordId);
      }
      return;
    }
    try {
      await _channel.invokeMethod('dbSetFavoriteWord', {
        'wordId': wordId,
        'isFavorite': isFavorite,
      });
    } catch (_) {}
  }

  Future<List<PracticeEntry>> getPracticeHistory({int limit = 200}) async {
    if (inMemoryFallback) return List.of(_memHistory);
    try {
      final list = await _channel.invokeMethod<List<Object?>>(
        'dbGetPracticeHistory',
        {'limit': limit},
      );
      if (list == null) return [];
      return list
          .whereType<Map<Object?, Object?>>()
          .map(PracticeEntry.fromMap)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addPracticeHistory(PracticeEntry entry) async {
    if (inMemoryFallback) {
      _memHistory.insert(0, entry);
      return;
    }
    try {
      await _channel.invokeMethod('dbAddPracticeHistory', {
        'modeId': entry.modeId,
        'scenarioId': entry.scenarioId,
        'level': entry.level,
        'userText': entry.userText,
        'expectedText': entry.expectedText,
        'naturalSuggestion': entry.naturalSuggestion,
        'tamilFeedback': entry.tamilFeedback,
        'matchRatio': entry.matchRatio,
        'usedVoice': entry.usedVoice,
        'createdAt': entry.createdAt,
      });
    } catch (_) {}
  }

  Future<void> deleteAllProgress() async {
    if (inMemoryFallback) {
      _memLessons.clear();
      _memFavorites.clear();
      _memHistory.clear();
      return;
    }
    try {
      await _channel.invokeMethod('dbDeleteAllProgress');
    } catch (_) {}
  }
}
