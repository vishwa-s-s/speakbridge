import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:speakbridge/data/speakbridge_content.dart';
import 'package:speakbridge/engine/feedback_engine.dart';
import 'package:speakbridge/main.dart';
import 'package:speakbridge/services/native_bridge.dart';
import 'package:speakbridge/state/app_controller.dart';

void main() {
  group('Offline Content Integrity', () {
    test('contains all 7 required communication modes with scenarios', () {
      expect(SpeakBridgeContent.modes.length, 7);
      for (final mode in SpeakBridgeContent.modes) {
        final matching = SpeakBridgeContent.scenarios
            .where((s) => s.modeId == mode.id)
            .toList();
        expect(matching, isNotEmpty, reason: 'Mode ${mode.id} should have at least one scenario');
      }
    });

    test('contains lessons, vocabulary, and pronunciation exercises', () {
      expect(SpeakBridgeContent.lessons.length, greaterThanOrEqualTo(10));
      expect(SpeakBridgeContent.vocabulary.length, greaterThanOrEqualTo(20));
      expect(SpeakBridgeContent.pronunciationExercises.length, greaterThanOrEqualTo(6));
    });
  });

  group('FeedbackEngine', () {
    test('evaluates branching reply and gives supportive Tamil feedback', () {
      final scenario = SpeakBridgeContent.scenarios.first;
      final node = scenario.nodes[scenario.startNodeId]!;
      final result = FeedbackEngine.evaluateReply(node, 'I am feeling a bit tired today');
      expect(result.nextNodeId, 'n2_tired');
      expect(result.feedbackTa, isNotEmpty);
      expect(result.matchRatio, greaterThan(0.3));
    });

    test('gently coaches literal Tamil-to-English traps without penalizing accents', () {
      final interview = SpeakBridgeContent.scenarios
          .firstWhere((s) => s.id == 'interview_intro');
      final node = interview.nodes[interview.startNodeId]!;
      final res1 = FeedbackEngine.evaluateReply(node, 'Myself Karthik, I passed out in 2025');
      expect(res1.feedbackEn, contains('I am'));
      expect(res1.feedbackTa, contains('I am'));
    });

    test('searchTamilHelper finds Tanglish, Tamil, and English queries offline', () {
      final coffeeMatches = FeedbackEngine.searchTamilHelper('coffee');
      expect(coffeeMatches, isNotEmpty);
      final tanglishMatches = FeedbackEngine.searchTamilHelper('sandhegam');
      expect(tanglishMatches, isNotEmpty);
      final tamilMatches = FeedbackEngine.searchTamilHelper('புரியல');
      expect(tamilMatches, isNotEmpty);
    });
  });

  group('AppController & Persistence', () {
    test('tracks completed lessons, favorites, practice history, and reset', () async {
      final ctrl = AppController(bridge: NativeBridge(inMemoryFallback: true));
      await ctrl.init();

      await ctrl.toggleLessonCompleted('l_intro');
      expect(ctrl.completedLessonsCount, 1);
      expect(ctrl.streakDays, 1);

      await ctrl.toggleFavoriteWord('v1');
      expect(ctrl.favoriteWordIds.contains('v1'), isTrue);

      final node = SpeakBridgeContent.scenarios.first.nodes.values.first;
      final fb = FeedbackEngine.evaluateReply(node, 'I am fine thanks');
      await ctrl.recordPractice(
        modeId: 'everyday',
        scenarioId: 'everyday_morning',
        level: 'beginner',
        feedback: fb,
        usedVoice: true,
      );
      expect(ctrl.history.length, 1);
      expect(ctrl.voicePracticeCount, 1);

      await ctrl.deleteAllProgress();
      expect(ctrl.completedLessonsCount, 0);
      expect(ctrl.favoriteWordIds, isEmpty);
      expect(ctrl.history, isEmpty);
    });
  });

  testWidgets('SpeakBridgeApp renders and toggles Tamil/English UI', (tester) async {
    final ctrl = AppController(bridge: NativeBridge(inMemoryFallback: true));
    await tester.pumpWidget(SpeakBridgeApp(controller: ctrl));
    await tester.pumpAndSettle();

    expect(find.text('SpeakBridge'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);

    // Toggle to English UI
    await tester.tap(find.widgetWithText(ActionChip, 'EN'));
    await tester.pumpAndSettle();
    expect(find.text('Offline Voice Coach'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    expect(find.text('Speak'), findsOneWidget);
  });
}
