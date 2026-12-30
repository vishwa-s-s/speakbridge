import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/speakbridge_content.dart';
import '../models/speakbridge_models.dart';
import '../services/native_bridge.dart';

class AppController extends ChangeNotifier {
  final NativeBridge bridge;
  StreamSubscription<Map<Object?, Object?>>? _eventSub;

  bool initialized = false;
  bool isTamilUi = true;
  String themeMode = 'system'; // 'light', 'dark', 'system'
  SkillLevel selectedLevel = SkillLevel.beginner;
  double speechRate = 0.88; // gentle learner-friendly default
  int streakDays = 0;
  String lastActiveDate = '';
  bool hasSeenWelcome = false;

  DeviceCapabilities capabilities = const DeviceCapabilities();
  Map<String, CompletedLesson> completedLessons = {};
  Set<String> favoriteWordIds = {};
  List<PracticeEntry> history = [];

  // Live voice state
  bool isSpeaking = false;
  bool isListening = false;
  bool isRecording = false;
  double micLevel = 0.0;
  String partialTranscript = '';
  String lastAsrError = '';
  String lastTtsNotice = '';

  // Optional callbacks for active screen
  void Function(String text, bool onDevice)? onAsrFinal;
  void Function(String code, String message)? onAsrError;

  AppController({NativeBridge? bridge}) : bridge = bridge ?? NativeBridge();

  Future<void> init() async {
    _eventSub = bridge.events.listen(_handleNativeEvent);

    final settings = await bridge.getAllSettings();
    isTamilUi = (settings['uiLang'] ?? 'ta') == 'ta';
    themeMode = settings['themeMode'] ?? 'system';
    selectedLevel = SkillLevel.fromId(settings['level']);
    speechRate = double.tryParse(settings['speechRate'] ?? '') ?? 0.88;
    streakDays = int.tryParse(settings['streakDays'] ?? '') ?? 0;
    lastActiveDate = settings['lastActiveDate'] ?? '';
    hasSeenWelcome = settings['hasSeenWelcome'] == 'true';

    final completedList = await bridge.getCompletedLessons();
    completedLessons = {for (final c in completedList) c.lessonId: c};
    favoriteWordIds = await bridge.getFavoriteWordIds();
    history = await bridge.getPracticeHistory();
    capabilities = await bridge.getCapabilities();

    initialized = true;
    notifyListeners();
  }

  void _handleNativeEvent(Map<Object?, Object?> event) {
    final type = event['type']?.toString() ?? '';
    switch (type) {
      case 'tts_ready':
        final caps = event['capabilities'];
        if (caps is Map<Object?, Object?>) {
          capabilities = DeviceCapabilities.fromMap(caps);
        }
        notifyListeners();
        break;
      case 'tts_start':
        isSpeaking = true;
        lastTtsNotice = '';
        notifyListeners();
        break;
      case 'tts_done':
        isSpeaking = false;
        notifyListeners();
        break;
      case 'tts_error':
        isSpeaking = false;
        lastTtsNotice = event['message']?.toString() ??
            'Offline TTS voice is not available on this device.';
        notifyListeners();
        break;
      case 'asr_ready':
        isListening = true;
        lastAsrError = '';
        partialTranscript = '';
        notifyListeners();
        break;
      case 'asr_rms':
        micLevel = (event['level'] as num?)?.toDouble() ?? 0.0;
        notifyListeners();
        break;
      case 'asr_partial':
        partialTranscript = event['text']?.toString() ?? '';
        notifyListeners();
        break;
      case 'asr_end':
        notifyListeners();
        break;
      case 'asr_final':
        isListening = false;
        micLevel = 0.0;
        final text = event['text']?.toString().trim() ?? '';
        final onDevice = event['onDevice'] == true;
        partialTranscript = text;
        notifyListeners();
        if (text.isNotEmpty) {
          onAsrFinal?.call(text, onDevice);
        }
        break;
      case 'asr_error':
        isListening = false;
        micLevel = 0.0;
        final code = event['code']?.toString() ?? 'asr_error';
        final msg = event['message']?.toString() ?? 'Voice recognition stopped.';
        lastAsrError = msg;
        notifyListeners();
        onAsrError?.call(code, msg);
        break;
      case 'recording_playback_done':
        notifyListeners();
        break;
    }
  }

  Future<void> refreshCapabilities() async {
    capabilities = await bridge.getCapabilities();
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    isTamilUi = !isTamilUi;
    await bridge.setSetting('uiLang', isTamilUi ? 'ta' : 'en');
    notifyListeners();
  }

  Future<void> setLanguage(bool tamil) async {
    isTamilUi = tamil;
    await bridge.setSetting('uiLang', tamil ? 'ta' : 'en');
    notifyListeners();
  }

  Future<void> setThemeMode(String mode) async {
    themeMode = mode;
    await bridge.setSetting('themeMode', mode);
    notifyListeners();
  }

  Future<void> setLevel(SkillLevel level) async {
    selectedLevel = level;
    await bridge.setSetting('level', level.id);
    notifyListeners();
  }

  Future<void> setSpeechRate(double rate) async {
    speechRate = rate.clamp(0.5, 1.15);
    await bridge.setSetting('speechRate', speechRate.toStringAsFixed(2));
    notifyListeners();
  }

  Future<void> markWelcomeSeen() async {
    hasSeenWelcome = true;
    await bridge.setSetting('hasSeenWelcome', 'true');
    notifyListeners();
  }

  Future<bool> requestMicPermission() async {
    final granted = await bridge.requestMicPermission();
    await refreshCapabilities();
    return granted;
  }

  Future<String?> speakText(String text, {String lang = 'en-IN', bool slow = false}) async {
    final res = await bridge.speak(
      text: text,
      lang: lang,
      rate: slow ? 0.62 : speechRate,
      pitch: 1.0,
    );
    if (res['ok'] != true) {
      final msg = res['message']?.toString() ??
          (lang.startsWith('ta')
              ? 'Offline Tamil voice is not installed on this device.'
              : 'Offline English voice is not installed on this device.');
      lastTtsNotice = msg;
      isSpeaking = false;
      notifyListeners();
      return msg;
    }
    lastTtsNotice = '';
    return null;
  }

  Future<void> stopSpeaking() async {
    await bridge.stopSpeaking();
    isSpeaking = false;
    notifyListeners();
  }

  Future<String?> startListening({String lang = 'en-IN'}) async {
    lastAsrError = '';
    partialTranscript = '';
    final res = await bridge.startListening(lang: lang);
    if (res['ok'] != true) {
      final msg = res['message']?.toString() ??
          'Offline speech recognition is unavailable. Use text practice instead.';
      lastAsrError = msg;
      isListening = false;
      notifyListeners();
      return msg;
    }
    isListening = true;
    notifyListeners();
    return null;
  }

  Future<void> stopListening() async {
    await bridge.stopListening();
    isListening = false;
    micLevel = 0.0;
    notifyListeners();
  }

  Future<bool> startLocalRecording() async {
    final res = await bridge.startRecording();
    isRecording = res['ok'] == true;
    notifyListeners();
    return isRecording;
  }

  Future<void> stopLocalRecording() async {
    await bridge.stopRecording();
    isRecording = false;
    await refreshCapabilities();
  }

  Future<void> playLastRecording() async {
    await bridge.playLastRecording();
  }

  Future<int> deleteRecordings() async {
    final bytes = await bridge.deleteRecordings();
    await refreshCapabilities();
    return bytes;
  }

  Future<void> _updateStreak() async {
    final now = DateTime.now();
    final today = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (lastActiveDate == today) return;

    final yesterdayDate = now.subtract(const Duration(days: 1));
    final yesterday =
        '${yesterdayDate.year}-${yesterdayDate.month.toString().padLeft(2, '0')}-${yesterdayDate.day.toString().padLeft(2, '0')}';

    if (lastActiveDate == yesterday) {
      streakDays += 1;
    } else {
      streakDays = 1;
    }
    lastActiveDate = today;
    await bridge.setSetting('streakDays', streakDays.toString());
    await bridge.setSetting('lastActiveDate', lastActiveDate);
  }

  Future<void> toggleLessonCompleted(String lessonId) async {
    if (completedLessons.containsKey(lessonId)) return;
    await bridge.markLessonCompleted(lessonId, 1.0);
    completedLessons[lessonId] = CompletedLesson(
      lessonId: lessonId,
      completedAt: DateTime.now().millisecondsSinceEpoch,
      bestScore: 1.0,
      attempts: 1,
    );
    await _updateStreak();
    notifyListeners();
  }

  Future<void> toggleFavoriteWord(String wordId) async {
    final nowFav = !favoriteWordIds.contains(wordId);
    await bridge.setFavoriteWord(wordId, nowFav);
    if (nowFav) {
      favoriteWordIds.add(wordId);
    } else {
      favoriteWordIds.remove(wordId);
    }
    notifyListeners();
  }

  Future<void> recordPractice({
    required String modeId,
    required String scenarioId,
    required String level,
    required FeedbackResult feedback,
    required bool usedVoice,
  }) async {
    final entry = PracticeEntry(
      id: DateTime.now().millisecondsSinceEpoch,
      modeId: modeId,
      scenarioId: scenarioId,
      level: level,
      userText: feedback.userText,
      expectedText: feedback.expectedText,
      naturalSuggestion: feedback.naturalSuggestion,
      tamilFeedback: feedback.feedbackTa,
      matchRatio: feedback.matchRatio,
      usedVoice: usedVoice,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await bridge.addPracticeHistory(entry);
    history.insert(0, entry);
    await _updateStreak();
    notifyListeners();
  }

  Future<void> deleteAllProgress() async {
    await bridge.deleteAllProgress();
    completedLessons.clear();
    favoriteWordIds.clear();
    history.clear();
    streakDays = 0;
    lastActiveDate = '';
    await refreshCapabilities();
  }

  /// Personalized revision items derived strictly from local practice history
  /// (items with lower phrase match ratio or repeated practice candidates).
  List<PracticeEntry> get revisionSuggestions {
    final seen = <String>{};
    final items = <PracticeEntry>[];
    for (final h in history) {
      if (h.matchRatio < 0.72 && h.naturalSuggestion.isNotEmpty) {
        if (seen.add(h.naturalSuggestion.toLowerCase())) {
          items.add(h);
        }
      }
      if (items.length >= 6) break;
    }
    return items;
  }

  int get voicePracticeCount => history.where((h) => h.usedVoice).length;

  int get completedLessonsCount => completedLessons.length;

  int get totalLessonsCount => SpeakBridgeContent.lessons.length;

  double get lessonProgressRatio =>
      totalLessonsCount == 0 ? 0 : completedLessonsCount / totalLessonsCount;

  @override
  void dispose() {
    _eventSub?.cancel();
    super.dispose();
  }
}
