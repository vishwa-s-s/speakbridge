import '../data/speakbridge_content.dart';
import '../models/speakbridge_models.dart';

class HelperMatch {
  final String english;
  final String tamil;
  final String explanationTa;
  final String exampleEn;
  final bool isLesson;

  const HelperMatch({
    required this.english,
    required this.tamil,
    required this.explanationTa,
    required this.exampleEn,
    this.isLesson = false,
  });
}

class _CoachingRule {
  final RegExp pattern;
  final String tipTa;
  final String tipEn;

  const _CoachingRule({
    required this.pattern,
    required this.tipTa,
    required this.tipEn,
  });
}

class _ScoredMatch {
  final HelperMatch match;
  final int score;

  const _ScoredMatch({required this.match, required this.score});
}

class FeedbackEngine {
  FeedbackEngine._();

  static const Map<String, String> _contractions = {
    "i'm": 'i am',
    "don't": 'do not',
    "didn't": 'did not',
    "can't": 'cannot',
    "won't": 'will not',
    "it's": 'it is',
    "that's": 'that is',
    "you're": 'you are',
    "we're": 'we are',
    "isn't": 'is not',
    "aren't": 'are not',
    "let's": 'let us',
    "i'll": 'i will',
    "i've": 'i have',
    "i'd": 'i would',
    "ma'am": 'madam',
  };

  static const Set<String> _stopWords = {
    'the',
    'a',
    'an',
    'is',
    'am',
    'are',
    'was',
    'were',
    'to',
    'of',
    'in',
    'on',
    'at',
    'and',
    'for',
    'it',
    'that',
    'this',
  };

  /// Common Tamil-to-English literal patterns coached gently with bilingual tips.
  static final List<_CoachingRule> _literalTrapRules = [
    _CoachingRule(
      pattern: RegExp(r'\bmyself\s+[a-z]'),
      tipTa:
          'குறிப்பு: "Myself ..." என்பதற்குப் பதில் "I am ..." அல்லது "My name is ..." என்று தொடங்கினால் மேலும் தொழில்முறையாக இருக்கும்.',
      tipEn:
          'Tip: Instead of "Myself...", try starting with "I am..." or "My name is...".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bpassed out\b'),
      tipTa:
          'குறிப்பு: கல்லூரிப் படிப்பை முடித்ததற்கு "I graduated" என்பதே உலகளாவிய இயல்பான ஆங்கிலம்.',
      tipEn:
          'Tip: Use "I graduated" instead of "I passed out" for completing college.',
    ),
    _CoachingRule(
      pattern: RegExp(r'\byesterday night\b'),
      tipTa:
          'குறிப்பு: "Yesterday night" என்பதை விட "last night" என்பதே இயல்பான ஆங்கிலம்.',
      tipEn: 'Tip: "Last night" sounds more natural than "yesterday night".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bdo the needful\b'),
      tipTa:
          'குறிப்பு: "do the needful" என்பதற்குப் பதில் "Please take care of this" என்று தெளிவாகக் கூறலாம்.',
      tipEn:
          'Tip: Try "Please take care of this" instead of "do the needful".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\brevert back\b'),
      tipTa:
          'குறிப்பு: "revert back" என்பதற்குப் பதில் "please reply" அல்லது "get back to me" பயன்படுத்தவும்.',
      tipEn:
          'Tip: "Please reply" or "get back to me" is cleaner than "revert back".',
    ),
    _CoachingRule(
      pattern: RegExp(
        r'\bi am having\s+(a|an|one|two|three|four|five|many|some|no|my|brother|sister|siblings|family|friend|friends|doubt|doubts|question|questions|idea|problem|issue|car|bike|phone|laptop|house|home|time|work|job|degree|experience|headache|fever|cold|cough)\b',
      ),
      tipTa:
          'குறிப்பு: உடைமை அல்லது குடும்பத்தைப் பற்றிச் சொல்லும்போது "I am having..." என்பதற்குப் பதில் "I have..." என்று சொல்வது இயல்பான ஆங்கிலம்.',
      tipEn:
          'Tip: For possession, family, or doubts, say "I have..." instead of "I am having...".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\breturn back\b'),
      tipTa:
          'குறிப்பு: "return" என்பதிலேயே "திரும்ப" என்ற அர்த்தம் உள்ளது. எனவே "return" அல்லது "give back / come back" போதும்.',
      tipEn:
          'Tip: "Return" already means back—try "return" or "come back" instead of "return back".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bdiscuss about\b'),
      tipTa:
          'குறிப்பு: "discuss" என்பதற்குப் பிறகு "about" தேவையில்லை. நேரடியாக "Let us discuss this" என்று சொல்லலாம்.',
      tipEn:
          'Tip: No need for "about" after "discuss"—say "discuss this" instead of "discuss about this".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bexplain me\b'),
      tipTa:
          'குறிப்பு: "explain me" என்பதற்குப் பதில் "explain to me" என்று சொல்வதே சரியான ஆங்கிலம்.',
      tipEn: 'Tip: Say "explain to me" instead of "explain me".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bone of my friend\b'),
      tipTa:
          'குறிப்பு: "one of my" என்பதற்குப் பிறகு பன்மைச் சொல் வர வேண்டும்—"one of my friends" என்று சொல்லுங்கள்.',
      tipEn:
          'Tip: Use the plural after "one of my"—say "one of my friends".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bvery good morning\b'),
      tipTa:
          'குறிப்பு: "Very good morning" என்பதற்குப் பதில் எளிமையாக "Good morning!" என்று சொல்வது இயல்பான ஆங்கிலம்.',
      tipEn:
          'Tip: A simple "Good morning!" sounds more natural than "very good morning".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bmore better\b'),
      tipTa:
          'குறிப்பு: "more better" என்று இரண்டையும் சேர்த்துச் சொல்ல வேண்டாம். "better" அல்லது "much better" என்று கூறுங்கள்.',
      tipEn:
          'Tip: Say "better" or "much better" instead of "more better".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bdid not went\b'),
      tipTa:
          'குறிப்பு: "didn\'t" உடன் எப்போதும் அடிப்படை வினைச்சொல் "go" வரும்—"I didn\'t go" என்று சொல்லுங்கள்.',
      tipEn: 'Tip: After "didn\'t", use the base verb—"didn\'t go".',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bam agree\b'),
      tipTa:
          'குறிப்பு: "I am agree" என்பதற்குப் பதில் "I agree" என்பதே சரியான ஆங்கிலம்.',
      tipEn: 'Tip: Say "I agree" instead of "I am agree".',
    ),
  ];

  /// Direct-command patterns softly upgraded to polite phrasing when not already softened.
  static final List<_CoachingRule> _politeFramingRules = [
    _CoachingRule(
      pattern: RegExp(r'\bgive me\b'),
      tipTa:
          'மரியாதை குறிப்பு: "Give me..." என்பதற்குப் பதில் "Could I have..." என்று கேட்டால் இன்னும் பணிவாகவும் இயல்பாகவும் இருக்கும்.',
      tipEn:
          'Polite tip: Instead of "give me", try "Could I have..." for a softer, polite request.',
    ),
    _CoachingRule(
      pattern: RegExp(r'\btell me\b'),
      tipTa:
          'மரியாதை குறிப்பு: "Tell me..." என்பதற்குப் பதில் "Could you tell me..." என்று கேட்டால் மேலும் மரியாதையாக இருக்கும்.',
      tipEn:
          'Polite tip: Instead of "tell me", try "Could you tell me..." for a warmer tone.',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bi want\b'),
      tipTa:
          'மரியாதை குறிப்பு: "I want..." என்பதற்குப் பதில் "I would like..." என்று சொல்வது பணிவான ஆங்கிலம்.',
      tipEn:
          'Polite tip: Try "I would like..." instead of "I want..." for a more polite tone.',
    ),
    _CoachingRule(
      pattern: RegExp(r'\bwait\b'),
      tipTa:
          'மரியாதை குறிப்பு: வெறும் "Wait" என்பதற்குப் பதில் "Hold on a moment, please" அல்லது "Could you wait a moment?" என்று சொல்லலாம்.',
      tipEn:
          'Polite tip: Instead of a direct "wait", try "Hold on a moment, please".',
    ),
  ];

  static final RegExp _alreadyPolitePattern = RegExp(
    r'\b(please|could you|could i|can you|can i|would you|may i|kindly|excuse me|sorry|hold on)\b',
  );

  static const List<String> _connectors = [
    'for example',
    'because',
    'however',
    'actually',
    'therefore',
    'although',
    'moreover',
    'besides',
  ];

  static String normalize(String input) {
    var text = input.toLowerCase().trim();
    text = text.replaceAll(RegExp(r'[^a-z0-9\s\x27]'), ' ');
    _contractions.forEach((k, v) {
      text = text.replaceAll(RegExp('\\b${RegExp.escape(k)}\\b'), v);
    });
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  static List<String> _contentTokens(String normalized) {
    return normalized
        .split(' ')
        .where((t) => t.length > 1 && !_stopWords.contains(t))
        .toList();
  }

  static _CoachingRule? _findFirstRule(
    String userNorm,
    List<_CoachingRule> rules,
  ) {
    for (final rule in rules) {
      if (rule.pattern.hasMatch(userNorm)) {
        return rule;
      }
    }
    return null;
  }

  static String? _findConnector(String userNorm) {
    for (final connector in _connectors) {
      if (RegExp('\\b${RegExp.escape(connector)}\\b').hasMatch(userNorm)) {
        return connector;
      }
    }
    return null;
  }

  /// Evaluates a learner's spoken or typed reply against the active node's
  /// branching rules and expected examples. Never penalizes Indian accents.
  static FeedbackResult evaluateReply(ConversationNode node, String rawUserText) {
    final userNorm = normalize(rawUserText);
    final userTokens = _contentTokens(userNorm).toSet();

    // 1. Check common Tamil-to-English literal phrasing traps gently
    final literalRule = _findFirstRule(userNorm, _literalTrapRules);

    // 2. Check polite-framing opportunities for direct commands
    final politeRule = !_alreadyPolitePattern.hasMatch(userNorm)
        ? _findFirstRule(userNorm, _politeFramingRules)
        : null;

    // Prioritize literal phrasing tip if both match; otherwise use polite-framing tip
    final activeTipTa = literalRule?.tipTa ?? politeRule?.tipTa;
    final activeTipEn = literalRule?.tipEn ?? politeRule?.tipEn;

    // 3. Find matching branch by keyword hit
    ReplyBranch? matchedBranch;
    int bestKeywordHits = 0;
    for (final branch in node.branches) {
      int hits = 0;
      for (final kw in branch.keywords) {
        final kwNorm = normalize(kw);
        if (kwNorm.isNotEmpty && userNorm.contains(kwNorm)) {
          hits++;
        }
      }
      if (hits > bestKeywordHits) {
        bestKeywordHits = hits;
        matchedBranch = branch;
      }
    }

    final expected = matchedBranch?.expectedExample ??
        (node.defaultExpected.isNotEmpty
            ? node.defaultExpected
            : node.quickReplies.firstOrNull ?? '');
    final natural = matchedBranch?.naturalAlternative ?? expected;
    final nextId = matchedBranch?.nextNodeId.isNotEmpty == true
        ? matchedBranch!.nextNodeId
        : node.defaultNextNodeId;

    final expectedTokens = _contentTokens(normalize(expected));
    final matched =
        expectedTokens.where((t) => userTokens.contains(t)).toSet().toList();
    final suggested = expectedTokens
        .where((t) => !userTokens.contains(t))
        .toSet()
        .take(4)
        .toList();

    double ratio;
    if (expectedTokens.isEmpty) {
      ratio = userTokens.isNotEmpty ? 0.85 : 0.0;
    } else {
      final tokenRatio = matched.length / expectedTokens.length;
      final lengthBonus =
          userTokens.length >= 4 ? 0.25 : (userTokens.length >= 2 ? 0.15 : 0.0);
      final branchBonus = matchedBranch != null ? 0.25 : 0.0;
      ratio = (tokenRatio + lengthBonus + branchBonus).clamp(0.0, 1.0);
    }

    if (userNorm.isEmpty) {
      ratio = 0.0;
    }

    final baseFeedbackTa = activeTipTa ??
        matchedBranch?.feedbackTa ??
        (ratio >= 0.7
            ? 'அருமை! உங்கள் கருத்து மிகத் தெளிவாகவும் இயல்பாகவும் உள்ளது.'
            : ratio >= 0.4
                ? 'நல்ல முயற்சி! கீழே உள்ள இயல்பான ஆங்கில வாக்கியத்தை மீண்டும் சொல்லிப் பழகுங்கள்.'
                : 'பரவாயில்லை! தயங்காமல் முயற்சி செய்ததே பெரிய வெற்றி. கீழே உள்ள எளிய வாக்கியத்தை மெதுவாகப் பயிற்சி செய்யுங்கள்.');

    final baseFeedbackEn = activeTipEn ??
        matchedBranch?.feedbackEn ??
        (ratio >= 0.7
            ? 'Great job! Your message is clear and natural.'
            : ratio >= 0.4
                ? 'Good effort! Try the natural phrasing below to sound even smoother.'
                : 'Nice try! Every attempt builds confidence. Listen to the example and try again anytime.');

    // 4. Sentence-completeness & connector coaching
    final wordCount = userNorm.isEmpty ? 0 : userNorm.split(' ').length;
    final usedConnector = _findConnector(userNorm);

    String confTa;
    String confEn;
    if (usedConnector != null) {
      confTa =
          'தன்னம்பிக்கை: "$usedConnector" என்ற இணைப்புச் சொல்லைச் சரியாகப் பயன்படுத்தியுள்ளீர்கள்—அருமை!';
      confEn =
          'Confidence: Great use of the connector "$usedConnector" to link your ideas clearly!';
    } else if (wordCount >= 6) {
      confTa = 'தன்னம்பிக்கை: முழுமையான வாக்கியமாகப் பேசினீர்கள்—சூப்பர்!';
      confEn = 'Confidence: You formed a complete sentence—well done!';
    } else if (wordCount >= 2) {
      confTa =
          'தன்னம்பிக்கை: நல்ல சுருக்கமான பதில். இன்னும் ஒரு வார்த்தை சேர்த்தால் முழு வாக்கியமாகும்.';
      confEn =
          'Confidence: Good short reply. Adding one extra detail makes it even stronger.';
    } else {
      confTa = 'தன்னம்பிக்கை: மெதுவாகத் தொடங்குங்கள், நேரக் கட்டுப்பாடு இல்லை!';
      confEn = 'Confidence: Take your time—no timer, no pressure!';
    }

    // Surface polite tip in confidence note if a literal trap occupied the main feedback slot
    if (literalRule != null && politeRule != null) {
      confTa = '$confTa ${politeRule.tipTa}';
      confEn = '$confEn ${politeRule.tipEn}';
    }

    return FeedbackResult(
      userText: rawUserText.trim(),
      expectedText: expected,
      naturalSuggestion: natural,
      feedbackTa: baseFeedbackTa,
      feedbackEn: baseFeedbackEn,
      confidenceNoteTa: confTa,
      confidenceNoteEn: confEn,
      matchRatio: ratio,
      matchedWords: matched,
      suggestedWords: suggested,
      nextNodeId: nextId,
    );
  }

  static List<String> _tokenizeQuery(String raw) {
    final cleaned = raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    if (cleaned.isEmpty) return const [];
    return cleaned.split(' ').where((t) => t.isNotEmpty).toList();
  }

  static bool _isWithinEditDistance(String a, String b, int maxDistance) {
    if ((a.length - b.length).abs() > maxDistance) return false;
    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);

    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      var rowMin = curr[0];
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        final val = _min3(
          prev[j] + 1,
          curr[j - 1] + 1,
          prev[j - 1] + cost,
        );
        curr[j] = val;
        if (val < rowMin) rowMin = val;
      }
      if (rowMin > maxDistance) return false;
      for (var j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length] <= maxDistance;
  }

  static int _min3(int a, int b, int c) {
    final ab = a < b ? a : b;
    return ab < c ? ab : c;
  }

  static int _scoreTextFields({
    required String fullQuery,
    required List<String> queryTokens,
    required List<String> primaryFields,
    required List<String> secondaryFields,
  }) {
    var score = 0;
    final lowerPrimary = primaryFields.map((f) => f.toLowerCase().trim()).toList();
    final lowerSecondary =
        secondaryFields.map((f) => f.toLowerCase().trim()).toList();
    final allFields = [...lowerPrimary, ...lowerSecondary];

    // Exact match on primary field
    for (final field in lowerPrimary) {
      if (field == fullQuery) {
        score += 120;
        break;
      }
    }

    // Prefix match on primary field
    for (final field in lowerPrimary) {
      if (field.startsWith(fullQuery)) {
        score += 70;
        break;
      }
    }

    // Full phrase substring match
    if (lowerPrimary.any((f) => f.contains(fullQuery))) {
      score += 40;
    } else if (lowerSecondary.any((f) => f.contains(fullQuery))) {
      score += 20;
    }

    // Token-level scoring (supports multi-word & fuzzy matching)
    if (queryTokens.isNotEmpty) {
      final candidateWords = allFields
          .expand((f) => f.split(RegExp(r'[\s,.;:!?()/\-]+')))
          .where((w) => w.isNotEmpty)
          .toList();

      var matchedTokens = 0;
      for (final qt in queryTokens) {
        if (lowerPrimary.any((f) => f == qt)) {
          score += 50;
          matchedTokens++;
        } else if (candidateWords.any((w) => w == qt)) {
          score += 32;
          matchedTokens++;
        } else if (candidateWords.any((w) => w.startsWith(qt))) {
          score += 22;
          matchedTokens++;
        } else if (allFields.any((f) => f.contains(qt))) {
          score += 14;
          matchedTokens++;
        } else if (qt.length >= 4 &&
            RegExp(r'^[a-z]+$').hasMatch(qt) &&
            candidateWords.any((w) =>
                w.length >= 4 &&
                RegExp(r'^[a-z]+$').hasMatch(w) &&
                _isWithinEditDistance(qt, w, 1))) {
          score += 10;
          matchedTokens++;
        }
      }

      if (queryTokens.length > 1 && matchedTokens == queryTokens.length) {
        score += 30;
      }
    }

    return score;
  }

  /// Offline Tamil, Tanglish, and English helper lookup with ranked fuzzy/token matching.
  static List<HelperMatch> searchTamilHelper(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return SpeakBridgeContent.lessons.take(5).map((l) {
        return HelperMatch(
          english: l.naturalEn,
          tamil: l.tamilExpression,
          explanationTa: l.grammarExplanationTa,
          exampleEn: l.exampleSentence,
          isLesson: true,
        );
      }).toList();
    }

    final queryTokens = _tokenizeQuery(q);
    final scored = <_ScoredMatch>[];

    for (final l in SpeakBridgeContent.lessons) {
      final baseScore = _scoreTextFields(
        fullQuery: q,
        queryTokens: queryTokens,
        primaryFields: [l.tamilExpression, l.transliteration, l.naturalEn],
        secondaryFields: [l.literalTrapEn, l.exampleSentence, l.exampleTamil],
      );
      if (baseScore > 0) {
        scored.add(_ScoredMatch(
          score: baseScore + 1, // Slight tie-breaker toward richer lesson cards
          match: HelperMatch(
            english: l.naturalEn,
            tamil: l.tamilExpression,
            explanationTa: l.grammarExplanationTa,
            exampleEn: l.exampleSentence,
            isLesson: true,
          ),
        ));
      }
    }

    for (final v in SpeakBridgeContent.vocabulary) {
      final baseScore = _scoreTextFields(
        fullQuery: q,
        queryTokens: queryTokens,
        primaryFields: [v.tamil, v.tanglish, v.english],
        secondaryFields: [v.exampleEn, v.exampleTa, v.category],
      );
      if (baseScore > 0) {
        scored.add(_ScoredMatch(
          score: baseScore,
          match: HelperMatch(
            english: v.english,
            tamil: v.tamil,
            explanationTa: v.exampleTa,
            exampleEn: v.exampleEn,
            isLesson: false,
          ),
        ));
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));

    final seenKeys = <String>{};
    final results = <HelperMatch>[];
    for (final entry in scored) {
      final key =
          '${entry.match.english.toLowerCase()}|${entry.match.tamil.toLowerCase()}';
      if (seenKeys.add(key)) {
        results.add(entry.match);
        if (results.length >= 12) break;
      }
    }

    return results;
  }
}
