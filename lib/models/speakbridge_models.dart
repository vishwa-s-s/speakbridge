enum SkillLevel {
  beginner,
  intermediate,
  advanced;

  String get id => name;

  String label(bool isTamil) {
    switch (this) {
      case SkillLevel.beginner:
        return isTamil ? 'ஆரம்ப நிலை' : 'Beginner';
      case SkillLevel.intermediate:
        return isTamil ? 'இடைநிலை' : 'Intermediate';
      case SkillLevel.advanced:
        return isTamil ? 'மேம்பட்ட நிலை' : 'Advanced';
    }
  }

  static SkillLevel fromId(String? id) {
    return SkillLevel.values.firstWhere(
      (e) => e.name == id,
      orElse: () => SkillLevel.beginner,
    );
  }
}

class CommunicationMode {
  final String id;
  final String titleEn;
  final String titleTa;
  final String descEn;
  final String descTa;
  final String iconName;
  final int colorHex;

  const CommunicationMode({
    required this.id,
    required this.titleEn,
    required this.titleTa,
    required this.descEn,
    required this.descTa,
    required this.iconName,
    required this.colorHex,
  });

  String title(bool isTamil) => isTamil ? titleTa : titleEn;
  String desc(bool isTamil) => isTamil ? descTa : descEn;
}

class ReplyBranch {
  final List<String> keywords;
  final String expectedExample;
  final String naturalAlternative;
  final String nextNodeId;
  final String feedbackTa;
  final String feedbackEn;

  const ReplyBranch({
    required this.keywords,
    required this.expectedExample,
    required this.naturalAlternative,
    required this.nextNodeId,
    required this.feedbackTa,
    required this.feedbackEn,
  });
}

class ConversationNode {
  final String id;
  final String aiText;
  final String aiTamilMeaning;
  final String hintEn;
  final String hintTa;
  final String grammarNoteTa;
  final List<String> quickReplies;
  final List<ReplyBranch> branches;
  final String defaultNextNodeId;
  final String defaultExpected;
  final bool isEnd;

  const ConversationNode({
    required this.id,
    required this.aiText,
    required this.aiTamilMeaning,
    required this.hintEn,
    required this.hintTa,
    required this.grammarNoteTa,
    this.quickReplies = const [],
    this.branches = const [],
    this.defaultNextNodeId = '',
    this.defaultExpected = '',
    this.isEnd = false,
  });
}

class ConversationScenario {
  final String id;
  final String modeId;
  final SkillLevel level;
  final String titleEn;
  final String titleTa;
  final String roleEn;
  final String roleTa;
  final String startNodeId;
  final Map<String, ConversationNode> nodes;

  const ConversationScenario({
    required this.id,
    required this.modeId,
    required this.level,
    required this.titleEn,
    required this.titleTa,
    required this.roleEn,
    required this.roleTa,
    required this.startNodeId,
    required this.nodes,
  });

  String title(bool isTamil) => isTamil ? titleTa : titleEn;
  String role(bool isTamil) => isTamil ? roleTa : roleEn;
}

class TamilEnglishLesson {
  final String id;
  final String modeId;
  final SkillLevel level;
  final String tamilExpression;
  final String transliteration;
  final String literalTrapEn;
  final String naturalEn;
  final String exampleSentence;
  final String exampleTamil;
  final String grammarExplanationTa;
  final String grammarExplanationEn;
  final String tipTa;

  const TamilEnglishLesson({
    required this.id,
    required this.modeId,
    required this.level,
    required this.tamilExpression,
    required this.transliteration,
    required this.literalTrapEn,
    required this.naturalEn,
    required this.exampleSentence,
    required this.exampleTamil,
    required this.grammarExplanationTa,
    required this.grammarExplanationEn,
    required this.tipTa,
  });
}

class VocabItem {
  final String id;
  final String english;
  final String tamil;
  final String tanglish;
  final String category;
  final SkillLevel level;
  final String exampleEn;
  final String exampleTa;
  final String noteTa;

  const VocabItem({
    required this.id,
    required this.english,
    required this.tamil,
    required this.tanglish,
    required this.category,
    required this.level,
    required this.exampleEn,
    required this.exampleTa,
    this.noteTa = '',
  });
}

class PronunciationExercise {
  final String id;
  final String soundFocus;
  final String titleEn;
  final String titleTa;
  final String targetSentence;
  final String contrastPair;
  final String guidanceTa;
  final String guidanceEn;
  final String accentNoteTa;

  const PronunciationExercise({
    required this.id,
    required this.soundFocus,
    required this.titleEn,
    required this.titleTa,
    required this.targetSentence,
    required this.contrastPair,
    required this.guidanceTa,
    required this.guidanceEn,
    required this.accentNoteTa,
  });
}

class FeedbackResult {
  final String userText;
  final String expectedText;
  final String naturalSuggestion;
  final String feedbackTa;
  final String feedbackEn;
  final String confidenceNoteTa;
  final String confidenceNoteEn;
  final double matchRatio;
  final List<String> matchedWords;
  final List<String> suggestedWords;
  final String nextNodeId;

  const FeedbackResult({
    required this.userText,
    required this.expectedText,
    required this.naturalSuggestion,
    required this.feedbackTa,
    required this.feedbackEn,
    required this.confidenceNoteTa,
    required this.confidenceNoteEn,
    required this.matchRatio,
    required this.matchedWords,
    required this.suggestedWords,
    required this.nextNodeId,
  });
}

class PracticeEntry {
  final int id;
  final String modeId;
  final String scenarioId;
  final String level;
  final String userText;
  final String expectedText;
  final String naturalSuggestion;
  final String tamilFeedback;
  final double matchRatio;
  final bool usedVoice;
  final int createdAt;

  const PracticeEntry({
    required this.id,
    required this.modeId,
    required this.scenarioId,
    required this.level,
    required this.userText,
    required this.expectedText,
    required this.naturalSuggestion,
    required this.tamilFeedback,
    required this.matchRatio,
    required this.usedVoice,
    required this.createdAt,
  });

  factory PracticeEntry.fromMap(Map<Object?, Object?> map) {
    return PracticeEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      modeId: (map['modeId'] as String?) ?? '',
      scenarioId: (map['scenarioId'] as String?) ?? '',
      level: (map['level'] as String?) ?? 'beginner',
      userText: (map['userText'] as String?) ?? '',
      expectedText: (map['expectedText'] as String?) ?? '',
      naturalSuggestion: (map['naturalSuggestion'] as String?) ?? '',
      tamilFeedback: (map['tamilFeedback'] as String?) ?? '',
      matchRatio: (map['matchRatio'] as num?)?.toDouble() ?? 0.0,
      usedVoice: map['usedVoice'] == true,
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
    );
  }
}

class CompletedLesson {
  final String lessonId;
  final int completedAt;
  final double bestScore;
  final int attempts;

  const CompletedLesson({
    required this.lessonId,
    required this.completedAt,
    required this.bestScore,
    required this.attempts,
  });

  factory CompletedLesson.fromMap(Map<Object?, Object?> map) {
    return CompletedLesson(
      lessonId: (map['lessonId'] as String?) ?? '',
      completedAt: (map['completedAt'] as num?)?.toInt() ?? 0,
      bestScore: (map['bestScore'] as num?)?.toDouble() ?? 0.0,
      attempts: (map['attempts'] as num?)?.toInt() ?? 1,
    );
  }
}

class DeviceCapabilities {
  final int apiLevel;
  final String androidRelease;
  final bool isLowRamDevice;
  final int totalRamMb;
  final bool hasMicPermission;
  final bool ttsReady;
  final bool hasOfflineEnglishTts;
  final bool hasOfflineTamilTts;
  final List<String> englishVoices;
  final List<String> tamilVoices;
  final bool onDeviceAsrAvailable;
  final bool anyAsrAvailable;
  final bool hasInternetPermission;
  final String engineType;
  final int recordingsBytes;
  final int databaseBytes;
  final bool hasLastRecording;

  const DeviceCapabilities({
    this.apiLevel = 0,
    this.androidRelease = 'Unknown',
    this.isLowRamDevice = false,
    this.totalRamMb = 0,
    this.hasMicPermission = false,
    this.ttsReady = false,
    this.hasOfflineEnglishTts = false,
    this.hasOfflineTamilTts = false,
    this.englishVoices = const [],
    this.tamilVoices = const [],
    this.onDeviceAsrAvailable = false,
    this.anyAsrAvailable = false,
    this.hasInternetPermission = false,
    this.engineType = 'offline_branching_engine',
    this.recordingsBytes = 0,
    this.databaseBytes = 0,
    this.hasLastRecording = false,
  });

  factory DeviceCapabilities.fromMap(Map<Object?, Object?> map) {
    return DeviceCapabilities(
      apiLevel: (map['apiLevel'] as num?)?.toInt() ?? 0,
      androidRelease: (map['androidRelease'] as String?) ?? 'Unknown',
      isLowRamDevice: map['isLowRamDevice'] == true,
      totalRamMb: (map['totalRamMb'] as num?)?.toInt() ?? 0,
      hasMicPermission: map['hasMicPermission'] == true,
      ttsReady: map['ttsReady'] == true,
      hasOfflineEnglishTts: map['hasOfflineEnglishTts'] == true,
      hasOfflineTamilTts: map['hasOfflineTamilTts'] == true,
      englishVoices: (map['englishVoices'] as List<Object?>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      tamilVoices: (map['tamilVoices'] as List<Object?>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      onDeviceAsrAvailable: map['onDeviceAsrAvailable'] == true,
      anyAsrAvailable: map['anyAsrAvailable'] == true,
      hasInternetPermission: map['hasInternetPermission'] == true,
      engineType: (map['engineType'] as String?) ?? 'offline_branching_engine',
      recordingsBytes: (map['recordingsBytes'] as num?)?.toInt() ?? 0,
      databaseBytes: (map['databaseBytes'] as num?)?.toInt() ?? 0,
      hasLastRecording: map['hasLastRecording'] == true,
    );
  }
}

class ChatMessage {
  final String id;
  final bool isCoach;
  final String text;
  final String tamilText;
  final bool usedVoice;
  final DateTime timestamp;
  final FeedbackResult? feedback;
  final String? engineLabel;

  const ChatMessage({
    required this.id,
    required this.isCoach,
    required this.text,
    this.tamilText = '',
    this.usedVoice = false,
    required this.timestamp,
    this.feedback,
    this.engineLabel,
  });
}
