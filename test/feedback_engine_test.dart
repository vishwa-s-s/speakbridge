import 'package:flutter_test/flutter_test.dart';
import 'package:speakbridge/data/speakbridge_content.dart';
import 'package:speakbridge/engine/feedback_engine.dart';
import 'package:speakbridge/models/speakbridge_models.dart';

void main() {
  final sampleNode = ConversationNode(
    id: 'test_node',
    aiText: 'How can I help you today?',
    aiTamilMeaning: 'இன்று நான் உங்களுக்கு எப்படி உதவ முடியும்?',
    hintEn: 'Share your request politely.',
    hintTa: 'உங்கள் தேவையை பணிவாகக் கூறுங்கள்.',
    grammarNoteTa: '',
    quickReplies: const ['Could I have a coffee, please?'],
    defaultExpected: 'Could I have a coffee, please?',
    defaultNextNodeId: 'next_node',
    branches: const [
      ReplyBranch(
        keywords: ['doubt', 'question'],
        expectedExample: 'I have a small doubt about this topic.',
        naturalAlternative: 'Could you clarify one quick question?',
        nextNodeId: 'doubt_node',
        feedbackTa: 'அருமை! கேள்வியைத் தெளிவாகக் கேட்டீர்கள்.',
        feedbackEn: 'Great job asking your question clearly!',
      ),
    ],
  );

  group('FeedbackEngine.normalize', () {
    test('expands contractions, lowercases, strips punctuation, and collapses spaces', () {
      expect(
        FeedbackEngine.normalize("  I'm   sure, I didn't go!  "),
        'i am sure i did not go',
      );
      expect(
        FeedbackEngine.normalize("Can't wait—it's going to be great."),
        'cannot wait it is going to be great',
      );
    });
  });

  group('FeedbackEngine Tamil-to-English literal coaching rules', () {
    final cases = <String, String>{
      'Myself Karthik from Chennai': 'I am',
      'I passed out from college in 2024': 'I graduated',
      'I studied yesterday night': 'last night',
      'Please do the needful': 'Please take care of this',
      'Please revert back soon': 'Please reply',
      "I'm having a doubt about this": 'I have',
      'I am having two brothers': 'I have',
      'I will return back the book tomorrow': 'return',
      'Let us discuss about the project': 'discuss',
      'Please explain me this topic': 'explain to me',
      'He is one of my friend': 'one of my friends',
      'Very good morning sir': 'Good morning',
      'This plan is more better': 'much better',
      "I didn't went to college yesterday": "didn't go",
      'I am agree with your point': 'I agree',
    };

    cases.forEach((input, expectedSnippet) {
      test('coaches "$input" with "$expectedSnippet"', () {
        final result = FeedbackEngine.evaluateReply(sampleNode, input);
        expect(
          result.feedbackEn.toLowerCase(),
          contains(expectedSnippet.toLowerCase()),
        );
        expect(result.feedbackTa, isNotEmpty);
        expect(result.confidenceNoteTa, isNotEmpty);
        expect(result.confidenceNoteEn, isNotEmpty);
      });
    });
  });

  group('FeedbackEngine polite-framing detection', () {
    test('suggests softer phrasing for direct commands', () {
      final giveRes = FeedbackEngine.evaluateReply(sampleNode, 'Give me a cup of coffee');
      expect(giveRes.feedbackEn, contains('Could I have'));
      expect(giveRes.feedbackTa, contains('Could I have'));

      final tellRes = FeedbackEngine.evaluateReply(sampleNode, 'Tell me the bus timing');
      expect(tellRes.feedbackEn, contains('Could you tell me'));
      expect(tellRes.feedbackTa, contains('Could you tell me'));

      final waitRes = FeedbackEngine.evaluateReply(sampleNode, 'Wait for two minutes');
      expect(waitRes.feedbackEn, contains('Hold on a moment'));
      expect(waitRes.feedbackTa, contains('Hold on a moment'));

      final wantRes = FeedbackEngine.evaluateReply(sampleNode, 'I want leave tomorrow');
      expect(wantRes.feedbackEn, contains('I would like'));
      expect(wantRes.feedbackTa, contains('I would like'));
    });

    test('does not flag already polite phrasing', () {
      final politeGive = FeedbackEngine.evaluateReply(
        sampleNode,
        'Could you please give me a cup of coffee?',
      );
      expect(politeGive.feedbackEn, isNot(contains('Polite tip:')));

      final politeTell = FeedbackEngine.evaluateReply(
        sampleNode,
        'Could you tell me the way to the station?',
      );
      expect(politeTell.feedbackEn, isNot(contains('Polite tip:')));

      final politeWait = FeedbackEngine.evaluateReply(
        sampleNode,
        'Please wait a moment while I check.',
      );
      expect(politeWait.feedbackEn, isNot(contains('Polite tip:')));
    });
  });

  group('FeedbackEngine connector praise & supportive scoring', () {
    for (final connector in ['because', 'however', 'actually', 'for example', 'therefore']) {
      test('praises use of connector "$connector"', () {
        final result = FeedbackEngine.evaluateReply(
          sampleNode,
          'I need help $connector I missed the class',
        );
        expect(result.confidenceNoteEn.toLowerCase(), contains(connector));
        expect(result.confidenceNoteTa.toLowerCase(), contains(connector));
      });
    }

    test('keeps short valid replies encouraging', () {
      final result = FeedbackEngine.evaluateReply(sampleNode, 'Yes coffee');
      expect(result.feedbackTa, isNotEmpty);
      expect(result.feedbackEn, isNotEmpty);
      expect(result.confidenceNoteEn, contains('Good short reply'));
      expect(result.matchRatio, greaterThan(0.2));
    });

    test('handles empty input gracefully with zero ratio', () {
      final result = FeedbackEngine.evaluateReply(sampleNode, '   ');
      expect(result.matchRatio, 0.0);
      expect(result.confidenceNoteTa, isNotEmpty);
      expect(result.confidenceNoteEn, isNotEmpty);
    });
  });

  group('FeedbackEngine.searchTamilHelper', () {
    test('returns top 5 lessons for empty query', () {
      final results = FeedbackEngine.searchTamilHelper('');
      expect(results.length, 5);
      expect(results.every((r) => r.isLesson), isTrue);
    });

    test('ranks exact/primary matches ahead of incidental substring matches', () {
      final sampleVocab = SpeakBridgeContent.vocabulary.first;
      final results = FeedbackEngine.searchTamilHelper(sampleVocab.english);
      expect(results, isNotEmpty);
      expect(
        results.first.english.toLowerCase(),
        contains(sampleVocab.english.toLowerCase()),
      );
    });

    test('supports Tamil script, Tanglish, multi-word, and 1-char fuzzy typos', () {
      expect(FeedbackEngine.searchTamilHelper('புரியல'), isNotEmpty);
      expect(FeedbackEngine.searchTamilHelper('sandhegam'), isNotEmpty);
      expect(FeedbackEngine.searchTamilHelper('sandegam'), isNotEmpty); // 1-char typo
      expect(FeedbackEngine.searchTamilHelper('cofee'), isNotEmpty); // 1-char typo
      expect(FeedbackEngine.searchTamilHelper('please coffee'), isNotEmpty);
    });

    test('returns at most 12 deduplicated matches', () {
      final results = FeedbackEngine.searchTamilHelper('a');
      expect(results.length, lessThanOrEqualTo(12));
      final keys = results.map((r) => '${r.english.toLowerCase()}|${r.tamil.toLowerCase()}').toSet();
      expect(keys.length, results.length);
    });
  });
}
