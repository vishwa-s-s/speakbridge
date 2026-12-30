import 'package:material_ui/material_ui.dart';
import '../../data/speakbridge_content.dart';
import '../../models/speakbridge_models.dart';
import '../../state/app_controller.dart';

class VocabularyScreen extends StatefulWidget {
  final AppController controller;

  const VocabularyScreen({super.key, required this.controller});

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  int _tabIndex = 0; // 0 = List, 1 = Flashcards, 2 = Pronunciation
  bool _favoritesOnly = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String? _recordingExerciseId;

  // Flashcard local session state (100% offline, zero external deps)
  bool _flashcardFavoritesOnly = false;
  List<String> _deckQueue = [];
  Set<String> _gotItIds = <String>{};
  int _reviewAgainCount = 0;
  bool _isCardFlipped = false;
  bool _deckInitialized = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<VocabItem> _activeFlashcardSource(AppController ctrl) {
    final all = SpeakBridgeContent.vocabulary;
    if (!_flashcardFavoritesOnly) return all;
    return all.where((w) => ctrl.favoriteWordIds.contains(w.id)).toList();
  }

  void _ensureDeckInitialized(AppController ctrl) {
    if (_deckInitialized) return;
    _deckInitialized = true;
    final src = _activeFlashcardSource(ctrl);
    _deckQueue = src.map((w) => w.id).toList();
    _gotItIds = <String>{};
    _reviewAgainCount = 0;
    _isCardFlipped = false;
  }

  void _resetFlashcardDeck(AppController ctrl, {bool? favoritesOnly}) {
    setState(() {
      if (favoritesOnly != null) {
        _flashcardFavoritesOnly = favoritesOnly;
      }
      final src = _activeFlashcardSource(ctrl);
      _deckQueue = src.map((w) => w.id).toList();
      _gotItIds = <String>{};
      _reviewAgainCount = 0;
      _isCardFlipped = false;
      _deckInitialized = true;
    });
  }

  void _markGotIt(String wordId) {
    setState(() {
      _gotItIds.add(wordId);
      if (_deckQueue.isNotEmpty && _deckQueue.first == wordId) {
        _deckQueue.removeAt(0);
      } else {
        _deckQueue.remove(wordId);
      }
      _isCardFlipped = false;
    });
  }

  void _markReviewAgain(String wordId) {
    setState(() {
      _reviewAgainCount += 1;
      if (_deckQueue.isNotEmpty && _deckQueue.first == wordId) {
        _deckQueue.removeAt(0);
      } else {
        _deckQueue.remove(wordId);
      }
      // Re-insert slightly later in the queue so active recall stays spaced
      if (_deckQueue.isEmpty) {
        _deckQueue.add(wordId);
      } else {
        final insertAt = _deckQueue.length >= 2 ? 2 : _deckQueue.length;
        _deckQueue.insert(insertAt, wordId);
      }
      _isCardFlipped = false;
    });
  }

  Future<void> _toggleRecordPractice(String exerciseId) async {
    final ctrl = widget.controller;
    if (ctrl.isRecording) {
      await ctrl.stopLocalRecording();
      setState(() => _recordingExerciseId = null);
      return;
    }
    if (!ctrl.capabilities.hasMicPermission) {
      final ok = await ctrl.requestMicPermission();
      if (!ok) return;
    }
    final started = await ctrl.startLocalRecording();
    if (started && mounted) {
      setState(() => _recordingExerciseId = exerciseId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final isTa = ctrl.isTamilUi;
        final cs = Theme.of(context).colorScheme;

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: [
                    ButtonSegment(
                      value: 0,
                      icon: const Icon(Icons.menu_book_outlined, size: 17),
                      label: Text(
                        isTa ? 'பட்டியல்' : 'List',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: const Icon(Icons.style_outlined, size: 17),
                      label: Text(
                        isTa ? 'அட்டைகள்' : 'Flashcards',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ButtonSegment(
                      value: 2,
                      icon: const Icon(Icons.record_voice_over_outlined, size: 17),
                      label: Text(
                        isTa ? 'உச்சரிப்பு' : 'Pronunciation',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (s) {
                    final next = s.first;
                    if (next == 1) {
                      _ensureDeckInitialized(ctrl);
                    }
                    setState(() => _tabIndex = next);
                  },
                ),
              ),
            ),
            Expanded(
              child: _tabIndex == 0
                  ? _buildVocabularyList(context, ctrl, isTa, cs)
                  : _tabIndex == 1
                      ? _buildFlashcardsMode(context, ctrl, isTa, cs)
                      : _buildPronunciationList(context, ctrl, isTa, cs),
            ),
          ],
        );
      },
    );
  }

  Widget _buildVocabularyList(
    BuildContext context,
    AppController ctrl,
    bool isTa,
    ColorScheme cs,
  ) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final items = SpeakBridgeContent.vocabulary.where((v) {
      if (_favoritesOnly && !ctrl.favoriteWordIds.contains(v.id)) return false;
      if (q.isEmpty) return true;
      return v.english.toLowerCase().contains(q) ||
          v.tamil.toLowerCase().contains(q) ||
          v.tanglish.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        TextField(
          controller: _searchCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: isTa
                ? 'ஆங்கிலம், தமிழ் அல்லது Tanglish தேடல்...'
                : 'Search English, Tamil or Tanglish...',
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            FilterChip(
              avatar: Icon(
                _favoritesOnly ? Icons.favorite : Icons.favorite_border,
                size: 16,
              ),
              label: Text(
                isTa
                    ? 'விருப்பமானவை (${ctrl.favoriteWordIds.length})'
                    : 'Favorites (${ctrl.favoriteWordIds.length})',
              ),
              selected: _favoritesOnly,
              onSelected: (v) => setState(() => _favoritesOnly = v),
            ),
            const Spacer(),
            Text(
              '${items.length} ${isTa ? "சொற்கள்" : "words"}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(28),
            child: Center(
              child: Text(
                _favoritesOnly
                    ? (isTa
                        ? 'இன்னும் விருப்பச் சொற்கள் எதுவும் சேர்க்கப்படவில்லை.'
                        : 'No favorite words saved yet.')
                    : (isTa ? 'பொருத்தமான சொற்கள் இல்லை.' : 'No matching words found.'),
              ),
            ),
          ),
        ...items.map((w) {
          final isFav = ctrl.favoriteWordIds.contains(w.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            w.english,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: cs.primary,
                                ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            isFav ? Icons.favorite : Icons.favorite_border,
                            color: isFav ? const Color(0xFFDC2626) : cs.onSurfaceVariant,
                          ),
                          onPressed: () => ctrl.toggleFavoriteWord(w.id),
                        ),
                      ],
                    ),
                    Text(
                      w.tamil,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      w.exampleEn,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    Text(
                      w.exampleTa,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                    ),
                    if (w.noteTa.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        w.noteTa,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: cs.primary,
                              height: 1.35,
                            ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => ctrl.speakText(w.english, slow: false),
                          icon: const Icon(Icons.volume_up_outlined, size: 18),
                          label: Text(isTa ? 'சொல்' : 'Word'),
                        ),
                        TextButton.icon(
                          onPressed: () => ctrl.speakText(w.exampleEn, slow: true),
                          icon: const Icon(Icons.slow_motion_video, size: 18),
                          label: Text(isTa ? 'மெதுவான வாக்கியம்' : 'Slow Sentence'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildFlashcardsMode(
    BuildContext context,
    AppController ctrl,
    bool isTa,
    ColorScheme cs,
  ) {
    _ensureDeckInitialized(ctrl);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final source = _activeFlashcardSource(ctrl);
    final byId = {for (final w in SpeakBridgeContent.vocabulary) w.id: w};

    // Prune IDs no longer in the active source (e.g., if user unfavorited while in Favorites deck)
    final validIds = source.map((w) => w.id).toSet();
    final queue = _deckQueue.where(validIds.contains).toList();
    final total = source.length;
    final mastered = _gotItIds.where(validIds.contains).length;
    final progress = total == 0 ? 0.0 : (mastered / total).clamp(0.0, 1.0);

    final currentWord = queue.isNotEmpty ? byId[queue.first] : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        // Deck filter & reset bar
        Row(
          children: [
            ChoiceChip(
              label: Text(
                isTa
                    ? 'அனைத்தும் (${SpeakBridgeContent.vocabulary.length})'
                    : 'All (${SpeakBridgeContent.vocabulary.length})',
              ),
              selected: !_flashcardFavoritesOnly,
              onSelected: (_) => _resetFlashcardDeck(ctrl, favoritesOnly: false),
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              avatar: Icon(
                _flashcardFavoritesOnly ? Icons.favorite : Icons.favorite_border,
                size: 15,
              ),
              label: Text(
                isTa
                    ? 'விருப்பம் (${ctrl.favoriteWordIds.length})'
                    : 'Favorites (${ctrl.favoriteWordIds.length})',
              ),
              selected: _flashcardFavoritesOnly,
              onSelected: (_) => _resetFlashcardDeck(ctrl, favoritesOnly: true),
            ),
            const Spacer(),
            IconButton(
              tooltip: isTa ? 'மீண்டும் தொடங்கு' : 'Reset deck',
              onPressed: () => _resetFlashcardDeck(ctrl),
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (total == 0)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.favorite_border_rounded, size: 36, color: cs.onSurfaceVariant),
                  const SizedBox(height: 10),
                  Text(
                    isTa
                        ? 'விருப்பச் சொற்கள் இன்னும் இல்லை. முதலில் பட்டியலில் ♡ தட்டி சேர்க்கவும்.'
                        : 'No favorite words yet. Tap ♡ in List mode to build a personal deck.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: () => _resetFlashcardDeck(ctrl, favoritesOnly: false),
                    child: Text(isTa ? 'அனைத்துச் சொற்களையும் பழகு' : 'Practice all words'),
                  ),
                ],
              ),
            ),
          )
        else ...[
          // Session progress summary
          Row(
            children: [
              Text(
                isTa ? 'நினைவில் வந்தவை: $mastered / $total' : 'Got it: $mastered / $total',
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                isTa ? 'மீதம்: ${queue.length}' : '${queue.length} left',
                style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: cs.surfaceContainerHighest.withValues(alpha: isDark ? 0.5 : 0.7),
            ),
          ),
          if (_reviewAgainCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              isTa
                  ? 'மீண்டும் பயிற்சிக்குச் சேர்த்தவை: $_reviewAgainCount'
                  : 'Queued for extra recall: $_reviewAgainCount',
              style: theme.textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 14),

          if (currentWord == null)
            Card(
              color: cs.primaryContainer.withValues(alpha: isDark ? 0.35 : 0.5),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                child: Column(
                  children: [
                    Icon(Icons.celebration_outlined, size: 42, color: cs.primary),
                    const SizedBox(height: 10),
                    Text(
                      isTa ? 'சிறப்பான பயிற்சி!' : 'Session complete!',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isTa
                          ? 'இந்தத் தொகுப்பில் உள்ள $total சொற்களையும் நினைவுகூர்ந்து முடித்தீர்கள்.'
                          : 'You recalled all $total words in this local session.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _resetFlashcardDeck(ctrl),
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(isTa ? 'மீண்டும் பழகு' : 'Practice Again'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            // Active recall flip card
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
                    child: child,
                  ),
                );
              },
              child: _FlashcardSurface(
                key: ValueKey('${currentWord.id}_$_isCardFlipped'),
                word: currentWord,
                isFlipped: _isCardFlipped,
                isTa: isTa,
                isFav: ctrl.favoriteWordIds.contains(currentWord.id),
                onToggleFav: () => ctrl.toggleFavoriteWord(currentWord.id),
                onTapFlip: () => setState(() => _isCardFlipped = !_isCardFlipped),
                onListenWord: () => ctrl.speakText(currentWord.english, slow: false),
                onListenSlow: () => ctrl.speakText(currentWord.exampleEn, slow: true),
              ),
            ),
            const SizedBox(height: 14),

            if (!_isCardFlipped)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => setState(() => _isCardFlipped = true),
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(isTa ? 'விடையைக் காட்டு' : 'Show Answer'),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _markReviewAgain(currentWord.id),
                      icon: const Icon(Icons.replay_rounded, size: 18),
                      label: Text(isTa ? 'மீண்டும் பழகு' : 'Review again'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _markGotIt(currentWord.id),
                      icon: const Icon(Icons.check_circle_outline, size: 18),
                      label: Text(isTa ? 'நினைவு வந்தது' : 'Got it'),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 10),
            Text(
              isTa
                  ? 'முதலில் ஆங்கிலத்தில் சொல்லிப் பாருங்கள், பிறகு அட்டையைத் தட்டிச் சரிபார்க்கவும்.'
                  : 'Try saying the English phrase aloud first, then tap the card to check.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildPronunciationList(
    BuildContext context,
    AppController ctrl,
    bool isTa,
    ColorScheme cs,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.volunteer_activism_outlined, color: cs.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isTa
                      ? 'இந்திய உச்சரிப்பு எப்போதும் மதிக்கப்படும்! இங்கு துல்லியமான ஒலி மதிப்பெண் (phoneme score) வழங்குவதாக நாங்கள் பொய்யாகக் கூறவில்லை—உங்கள் குரலை உள்ளூரில் பதிவு செய்து மாதிரி ஆடியோவுடன் ஒப்பிட்டுப் பழகுங்கள்.'
                      : 'Indian accents are respected and never penalized. SpeakBridge does not fake phoneme-level scores—listen to reference audio and optionally record yourself locally to compare.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...SpeakBridgeContent.pronunciationExercises.map((ex) {
          final isRecThis = ctrl.isRecording && _recordingExerciseId == ex.id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: cs.secondaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ex.soundFocus,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cs.onSecondaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isTa ? ex.titleTa : ex.titleEn,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ex.contrastPair,
                      style: TextStyle(
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '"${ex.targetSentence}"',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isTa ? ex.guidanceTa : ex.guidanceEn,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ex.accentNoteTa,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: cs.primary,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => ctrl.speakText(ex.targetSentence, slow: false),
                          icon: const Icon(Icons.volume_up_outlined, size: 18),
                          label: Text(isTa ? 'மாதிரி குரல்' : 'Reference'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => ctrl.speakText(ex.targetSentence, slow: true),
                          icon: const Icon(Icons.slow_motion_video, size: 18),
                          label: Text(isTa ? 'மெதுவாக' : 'Slow'),
                        ),
                        OutlinedButton.icon(
                          style: isRecThis
                              ? OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFFDC2626),
                                  side: const BorderSide(color: Color(0xFFDC2626)),
                                )
                              : null,
                          onPressed: () => _toggleRecordPractice(ex.id),
                          icon: Icon(
                            isRecThis ? Icons.stop_circle_outlined : Icons.fiber_manual_record,
                            size: 18,
                          ),
                          label: Text(
                            isRecThis
                                ? (isTa ? 'நிறுத்து' : 'Stop Rec')
                                : (isTa ? 'பதிவு செய்' : 'Record Me'),
                          ),
                        ),
                        if (ctrl.capabilities.hasLastRecording)
                          TextButton.icon(
                            onPressed: ctrl.playLastRecording,
                            icon: const Icon(Icons.play_arrow, size: 18),
                            label: Text(isTa ? 'என் குரல்' : 'Play Mine'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _FlashcardSurface extends StatelessWidget {
  final VocabItem word;
  final bool isFlipped;
  final bool isTa;
  final bool isFav;
  final VoidCallback onToggleFav;
  final VoidCallback onTapFlip;
  final VoidCallback onListenWord;
  final VoidCallback onListenSlow;

  const _FlashcardSurface({
    super.key,
    required this.word,
    required this.isFlipped,
    required this.isTa,
    required this.isFav,
    required this.onToggleFav,
    required this.onTapFlip,
    required this.onListenWord,
    required this.onListenSlow,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final cardColor = isFlipped
        ? cs.primaryContainer.withValues(alpha: isDark ? 0.34 : 0.42)
        : cs.surfaceContainerLow;
    final borderColor = isFlipped
        ? cs.primary.withValues(alpha: 0.45)
        : cs.outlineVariant.withValues(alpha: 0.7);

    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTapFlip,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 250),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: isFlipped ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: cs.secondaryContainer.withValues(alpha: isDark ? 0.6 : 0.85),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${word.category} • ${word.level.label(isTa)}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cs.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? const Color(0xFFDC2626) : cs.onSurfaceVariant,
                      size: 20,
                    ),
                    onPressed: onToggleFav,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (!isFlipped) ...[
                Text(
                  isTa ? 'இயல்பான ஆங்கிலத்தில் எப்படிச் சொல்வீர்கள்?' : 'How do you say this in natural English?',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                Text(
                  word.tamil,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  word.tanglish,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 28),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.touch_app_outlined, size: 15, color: cs.onSurfaceVariant),
                        const SizedBox(width: 5),
                        Text(
                          isTa ? 'விடையைக் காண தட்டவும்' : 'Tap to flip',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                Text(
                  word.english,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${word.tamil}  •  ${word.tanglish}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surface.withValues(alpha: isDark ? 0.45 : 0.8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        word.exampleEn,
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        word.exampleTa,
                        style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                      if (word.noteTa.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          word.noteTa,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.primary,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: onListenWord,
                      icon: const Icon(Icons.volume_up_outlined, size: 18),
                      label: Text(isTa ? 'கேட்க' : 'Listen'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onListenSlow,
                      icon: const Icon(Icons.slow_motion_video, size: 18),
                      label: Text(isTa ? 'மெதுவாக' : 'Slow'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
