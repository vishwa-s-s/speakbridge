import 'dart:math';

import 'package:material_ui/material_ui.dart';
import '../../data/speakbridge_content.dart';
import '../../models/speakbridge_models.dart';
import '../../state/app_controller.dart';

class LessonsScreen extends StatefulWidget {
  final AppController controller;

  const LessonsScreen({super.key, required this.controller});

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  SkillLevel? _filterLevel;
  final Set<String> _passedQuizIds = <String>{};

  Future<void> _openQuickCheck(TamilEnglishLesson lesson) async {
    final passed = await showDialog<bool>(
      context: context,
      builder: (_) => _QuickCheckDialog(
        lesson: lesson,
        allLessons: SpeakBridgeContent.lessons,
        controller: widget.controller,
      ),
    );
    if (passed == true && mounted) {
      setState(() => _passedQuizIds.add(lesson.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final isTa = ctrl.isTamilUi;
        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        final isDark = theme.brightness == Brightness.dark;

        final allLessons = SpeakBridgeContent.lessons;
        final totalCount = allLessons.length;
        final doneCount = ctrl.completedLessonsCount;
        final progress = totalCount == 0 ? 0.0 : (doneCount / totalCount).clamp(0.0, 1.0);

        final filtered = _filterLevel == null
            ? allLessons
            : allLessons.where((l) => l.level == _filterLevel).toList();

        final trapBg = isDark
            ? const Color(0xFF7F1D1D).withValues(alpha: 0.35)
            : const Color(0xFFFEE2E2).withValues(alpha: 0.65);
        final trapFg = isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B);

        final naturalBg = isDark
            ? const Color(0xFF134E4A).withValues(alpha: 0.45)
            : const Color(0xFFCCFBF1).withValues(alpha: 0.7);
        final naturalFg = isDark ? const Color(0xFF5EEAD4) : const Color(0xFF115E59);

        final tipBg = isDark
            ? const Color(0xFF78350F).withValues(alpha: 0.35)
            : const Color(0xFFFEF3C7).withValues(alpha: 0.8);
        final tipFg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text(
              isTa
                  ? 'தமிழ் → இயல்பான ஆங்கிலப் பாடங்கள்'
                  : 'Tamil → Natural English Lessons',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              isTa
                  ? 'நேரடி மொழிபெயர்ப்பு அல்ல—அன்றாடம் இயல்பாகப் பேசப்படும் ஆங்கில வாக்கியங்களைக் கற்றுக்கொள்ளுங்கள்.'
                  : 'Learn natural everyday English equivalents—not stiff literal translations.',
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 12),

            // Compact progress banner + Learn → Quick Check → Speak guide
            Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: cs.primaryContainer.withValues(alpha: isDark ? 0.32 : 0.45),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: cs.primary.withValues(alpha: 0.18)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.trending_up_rounded, size: 18, color: cs.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isTa
                                ? '$totalCount இல் $doneCount பாடங்கள் முடிந்தது'
                                : '$doneCount of $totalCount lessons completed',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${(progress * 100).round()}%',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: cs.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: cs.surface.withValues(alpha: isDark ? 0.35 : 0.7),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MethodStepChip(
                          label: isTa ? '1. கற்க' : '1. Learn',
                          icon: Icons.menu_book_outlined,
                          color: cs.primary,
                        ),
                        Icon(Icons.arrow_forward_rounded, size: 14, color: cs.onSurfaceVariant),
                        _MethodStepChip(
                          label: isTa ? '2. சிறு தேர்வு' : '2. Quick Check',
                          icon: Icons.quiz_outlined,
                          color: cs.primary,
                        ),
                        Icon(Icons.arrow_forward_rounded, size: 14, color: cs.onSurfaceVariant),
                        _MethodStepChip(
                          label: isTa ? '3. பேசவும்' : '3. Speak',
                          icon: Icons.record_voice_over_outlined,
                          color: cs.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(isTa ? 'அனைத்தும் ($totalCount)' : 'All ($totalCount)'),
                  selected: _filterLevel == null,
                  onSelected: (_) => setState(() => _filterLevel = null),
                ),
                ...SkillLevel.values.map((lvl) {
                  return ChoiceChip(
                    label: Text(lvl.label(isTa)),
                    selected: _filterLevel == lvl,
                    onSelected: (_) => setState(() => _filterLevel = lvl),
                  );
                }),
              ],
            ),
            const SizedBox(height: 14),

            ...filtered.map((lesson) {
              final done = ctrl.completedLessons.containsKey(lesson.id);
              final quizPassed = _passedQuizIds.contains(lesson.id);
              final mode = SpeakBridgeContent.modeById(lesson.modeId);
              final modeColor = Color(mode.colorHex);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: modeColor.withValues(alpha: isDark ? 0.24 : 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${mode.title(isTa)} • ${lesson.level.label(isTa)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? cs.onSurface : modeColor,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Spacer(),
                            if (quizPassed)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: naturalBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.verified_outlined, size: 13, color: naturalFg),
                                      const SizedBox(width: 3),
                                      Text(
                                        isTa ? 'தேர்வு ✓' : 'Quiz ✓',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: naturalFg,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (done)
                              Icon(Icons.check_circle, color: cs.primary, size: 22),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          lesson.tamilExpression,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          lesson.transliteration,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Literal trap vs natural English
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: trapBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${isTa ? "தவிர்க்க (நேரடி மொழிபெயர்ப்பு)" : "Avoid literal"}:  "${lesson.literalTrapEn}"',
                            style: TextStyle(
                              color: trapFg,
                              fontSize: 12.5,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: trapFg,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: naturalBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${isTa ? "இயல்பான ஆங்கிலம்" : "Natural English"}:  "${lesson.naturalEn}"',
                            style: TextStyle(
                              color: naturalFg,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        Text(
                          lesson.exampleSentence,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lesson.exampleTamil,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),

                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isTa ? 'இலக்கண விளக்கம்:' : 'Grammar Note:',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isTa ? lesson.grammarExplanationTa : lesson.grammarExplanationEn,
                                style: const TextStyle(fontSize: 12.5, height: 1.4),
                              ),
                            ],
                          ),
                        ),

                        if (lesson.tipTa.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: tipBg,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: tipFg.withValues(alpha: 0.22)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.lightbulb_outline_rounded, size: 16, color: tipFg),
                                const SizedBox(width: 7),
                                Expanded(
                                  child: Text(
                                    '${isTa ? "பயனுள்ள குறிப்பு: " : "Quick Tip: "}${lesson.tipTa}',
                                    style: TextStyle(
                                      color: tipFg,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: () => _openQuickCheck(lesson),
                              icon: Icon(
                                quizPassed ? Icons.replay_rounded : Icons.quiz_outlined,
                                size: 18,
                              ),
                              label: Text(
                                isTa ? 'சிறு தேர்வு' : 'Quick Check',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => ctrl.speakText(lesson.exampleSentence, slow: false),
                              icon: const Icon(Icons.volume_up_outlined, size: 18),
                              label: Text(isTa ? 'கேட்க' : 'Listen'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => ctrl.speakText(lesson.exampleSentence, slow: true),
                              icon: const Icon(Icons.slow_motion_video, size: 18),
                              label: Text(isTa ? 'மெதுவாக' : 'Slow'),
                            ),
                            FilledButton.icon(
                              onPressed: done
                                  ? null
                                  : () => ctrl.toggleLessonCompleted(lesson.id),
                              icon: Icon(done ? Icons.check : Icons.task_alt, size: 18),
                              label: Text(
                                done
                                    ? (isTa ? 'முடிந்தது' : 'Completed')
                                    : (isTa ? 'முடித்தேன்' : 'Mark Done'),
                              ),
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
      },
    );
  }
}

class _MethodStepChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;

  const _MethodStepChip({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizOption {
  final String text;
  final bool isCorrect;
  final bool isLiteralTrap;

  const _QuizOption({
    required this.text,
    required this.isCorrect,
    required this.isLiteralTrap,
  });
}

class _QuickCheckDialog extends StatefulWidget {
  final TamilEnglishLesson lesson;
  final List<TamilEnglishLesson> allLessons;
  final AppController controller;

  const _QuickCheckDialog({
    required this.lesson,
    required this.allLessons,
    required this.controller,
  });

  @override
  State<_QuickCheckDialog> createState() => _QuickCheckDialogState();
}

class _QuickCheckDialogState extends State<_QuickCheckDialog> {
  late List<_QuizOption> _options;
  _QuizOption? _selected;

  @override
  void initState() {
    super.initState();
    _options = _buildOptions();
  }

  List<_QuizOption> _buildOptions() {
    final target = widget.lesson;
    final used = <String>{
      target.naturalEn.trim().toLowerCase(),
      target.literalTrapEn.trim().toLowerCase(),
    };

    final options = <_QuizOption>[
      _QuizOption(
        text: target.naturalEn,
        isCorrect: true,
        isLiteralTrap: false,
      ),
      _QuizOption(
        text: target.literalTrapEn,
        isCorrect: false,
        isLiteralTrap: true,
      ),
    ];

    final candidates = widget.allLessons
        .where((l) => l.id != target.id)
        .toList()
      ..sort((a, b) {
        final aScore = (a.modeId == target.modeId ? 2 : 0) + (a.level == target.level ? 1 : 0);
        final bScore = (b.modeId == target.modeId ? 2 : 0) + (b.level == target.level ? 1 : 0);
        return bScore.compareTo(aScore);
      });

    for (final c in candidates) {
      if (options.length >= 4) break;
      final normalized = c.naturalEn.trim().toLowerCase();
      if (used.add(normalized)) {
        options.add(
          _QuizOption(
            text: c.naturalEn,
            isCorrect: false,
            isLiteralTrap: false,
          ),
        );
      }
    }

    options.shuffle(Random());
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isTa = ctrl.isTamilUi;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final lesson = widget.lesson;
    final alreadyDone = ctrl.completedLessons.containsKey(lesson.id);

    final answered = _selected != null;
    final isCorrect = _selected?.isCorrect == true;
    final isTrap = _selected?.isLiteralTrap == true;

    final okBg = isDark
        ? const Color(0xFF134E4A).withValues(alpha: 0.5)
        : const Color(0xFFCCFBF1).withValues(alpha: 0.78);
    final okFg = isDark ? const Color(0xFF5EEAD4) : const Color(0xFF115E59);

    final warnBg = isDark
        ? const Color(0xFF78350F).withValues(alpha: 0.4)
        : const Color(0xFFFEF3C7).withValues(alpha: 0.85);
    final warnFg = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

    return AlertDialog(
      scrollable: true,
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      title: Row(
        children: [
          Icon(Icons.quiz_outlined, color: cs.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isTa ? 'சிறு தேர்வு (Quick Check)' : 'Quick Check',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isTa
                  ? 'இந்தத் தமிழ் வாக்கியத்திற்கு மிகவும் இயல்பான ஆங்கிலம் எது?'
                  : 'Which is the most natural English way to say this?',
              style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.primaryContainer.withValues(alpha: isDark ? 0.35 : 0.48),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.tamilExpression,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lesson.transliteration,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            ..._options.map((opt) {
              final chosen = _selected == opt;
              Color? bg;
              Color borderColor = cs.outlineVariant;
              Color fg = cs.onSurface;
              IconData leading = Icons.radio_button_unchecked;

              if (answered && chosen && opt.isCorrect) {
                bg = okBg;
                borderColor = okFg;
                fg = okFg;
                leading = Icons.check_circle;
              } else if (answered && chosen && !opt.isCorrect) {
                bg = warnBg;
                borderColor = warnFg;
                fg = warnFg;
                leading = Icons.info_outline_rounded;
              } else if (chosen) {
                borderColor = cs.primary;
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: bg ?? cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _selected = opt),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor, width: chosen ? 1.6 : 1),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: Icon(leading, size: 18, color: fg),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              opt.text,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: chosen ? FontWeight.w700 : FontWeight.w500,
                                color: fg,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),

            if (answered) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCorrect ? okBg : warnBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isCorrect ? Icons.celebration_outlined : Icons.psychology_outlined,
                          size: 18,
                          color: isCorrect ? okFg : warnFg,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isCorrect
                                ? (isTa
                                    ? 'மிகச் சிறப்பு! இப்போது இதைச் சத்தமாகச் சொல்லிப் பழகுங்கள்!'
                                    : 'Great job! Now try saying it aloud!')
                                : isTrap
                                    ? (isTa
                                        ? 'நல்ல முயற்சி! இது நேரடி தமிழ் மொழிபெயர்ப்பு. இயல்பான வடிவத்தைத் தேர்ந்தெடுக்கவும்.'
                                        : 'Good try! That is a word-for-word translation trap. Try picking the natural English phrasing.')
                                    : (isTa
                                        ? 'சரி, மீண்டும் ஒருமுறை தமிழ் வாக்கியத்தைப் பார்த்து முயற்சிக்கவும்.'
                                        : 'Almost! Check the Tamil expression again and give it another try.'),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: isCorrect ? okFg : warnFg,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (isCorrect) ...[
                      const SizedBox(height: 8),
                      Text(
                        '"${lesson.exampleSentence}"',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        lesson.exampleTamil,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => ctrl.speakText(lesson.exampleSentence, slow: false),
                            icon: const Icon(Icons.volume_up_outlined, size: 16),
                            label: Text(isTa ? 'கேட்க' : 'Listen'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => ctrl.speakText(lesson.exampleSentence, slow: true),
                            icon: const Icon(Icons.slow_motion_video, size: 16),
                            label: Text(isTa ? 'மெதுவாக' : 'Slow'),
                          ),
                        ],
                      ),
                    ] else if (lesson.tipTa.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${isTa ? "குறிப்பு: " : "Hint: "}${lesson.tipTa}',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (answered && !isCorrect)
          TextButton(
            onPressed: () => setState(() => _selected = null),
            child: Text(isTa ? 'மீண்டும் முயற்சி' : 'Try Again'),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(isCorrect),
          child: Text(isTa ? 'மூடு' : 'Close'),
        ),
        if (isCorrect)
          FilledButton.icon(
            onPressed: () async {
              if (!alreadyDone) {
                await ctrl.toggleLessonCompleted(lesson.id);
              }
              if (context.mounted) {
                Navigator.of(context).pop(true);
              }
            },
            icon: const Icon(Icons.check, size: 18),
            label: Text(
              alreadyDone
                  ? (isTa ? 'முடிந்தது' : 'Done')
                  : (isTa ? 'முடித்தேன்' : 'Mark Done'),
            ),
          ),
      ],
    );
  }
}
