import 'package:material_ui/material_ui.dart';
import '../../data/speakbridge_content.dart';
import '../../engine/feedback_engine.dart';
import '../../models/speakbridge_models.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

class ConversationScreen extends StatefulWidget {
  final AppController controller;
  final ConversationScenario? initialScenario;

  const ConversationScreen({
    super.key,
    required this.controller,
    this.initialScenario,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen>
    with SingleTickerProviderStateMixin {
  late ConversationScenario _scenario;
  late ConversationNode _currentNode;
  final List<ChatMessage> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late AnimationController _pulseController;
  String? _voiceBannerMessage;
  bool _showHints = false;
  bool _repeatMode = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );

    _scenario = widget.initialScenario ?? SpeakBridgeContent.scenarios.first;
    _attachCallbacks();
    _startScenario(_scenario, speakGreeting: false);
  }

  @override
  void didUpdateWidget(covariant ConversationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialScenario != null &&
        widget.initialScenario!.id != _scenario.id) {
      _startScenario(widget.initialScenario!, speakGreeting: false);
    }
  }

  void _syncPulseAnimation(bool isListening) {
    if (isListening && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!isListening && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  void _attachCallbacks() {
    widget.controller.onAsrFinal = (text, onDevice) {
      if (!mounted) return;
      _syncPulseAnimation(false);
      _handleUserReply(text, usedVoice: true);
    };
    widget.controller.onAsrError = (code, message) {
      if (!mounted) return;
      _syncPulseAnimation(false);
      setState(() {
        _voiceBannerMessage = message;
      });
    };
  }

  void _startScenario(ConversationScenario scenario, {bool speakGreeting = true}) {
    final startNode = scenario.nodes[scenario.startNodeId] ?? scenario.nodes.values.first;
    setState(() {
      _scenario = scenario;
      _currentNode = startNode;
      _messages.clear();
      _voiceBannerMessage = null;
      _showHints = false;
      _repeatMode = false;
      _messages.add(
        ChatMessage(
          id: 'coach_${DateTime.now().microsecondsSinceEpoch}',
          isCoach: true,
          text: startNode.aiText,
          tamilText: startNode.aiTamilMeaning,
          timestamp: DateTime.now(),
          engineLabel: widget.controller.isTamilUi
              ? 'ஆஃப்லைன் கிளை உரையாடல்'
              : 'Offline Scripted',
        ),
      );
    });
    if (speakGreeting) {
      _speakCoach(startNode.aiText, slow: false);
    }
    _scrollToBottom();
  }

  Future<void> _speakCoach(String text, {bool slow = false}) async {
    final err = await widget.controller.speakText(text, lang: 'en-IN', slow: slow);
    if (err != null && mounted) {
      setState(() => _voiceBannerMessage = err);
    }
  }

  Future<void> _toggleMic() async {
    final ctrl = widget.controller;
    if (ctrl.isListening) {
      _syncPulseAnimation(false);
      await ctrl.stopListening();
      return;
    }

    if (!ctrl.capabilities.hasMicPermission) {
      final granted = await ctrl.requestMicPermission();
      if (!granted) {
        if (!mounted) return;
        setState(() {
          _voiceBannerMessage = ctrl.isTamilUi
              ? 'மைக்ரோஃபோன் அனுமதி மறுக்கப்பட்டது. கீழே தட்டச்சு செய்து பயிற்சி செய்யலாம்!'
              : 'Microphone permission denied. You can continue practicing with text input below.';
        });
        return;
      }
    }

    setState(() => _voiceBannerMessage = null);
    final err = await ctrl.startListening(lang: 'en-IN');
    if (err != null && mounted) {
      _syncPulseAnimation(false);
      setState(() => _voiceBannerMessage = err);
    }
  }

  Future<void> _handleUserReply(String rawText, {required bool usedVoice}) async {
    final text = rawText.trim();
    if (text.isEmpty) return;

    final feedback = FeedbackEngine.evaluateReply(_currentNode, text);
    final userMsg = ChatMessage(
      id: 'user_${DateTime.now().microsecondsSinceEpoch}',
      isCoach: false,
      text: text,
      usedVoice: usedVoice,
      timestamp: DateTime.now(),
      feedback: feedback,
    );

    setState(() {
      _messages.add(userMsg);
      _textController.clear();
      _voiceBannerMessage = null;
    });

    await widget.controller.recordPractice(
      modeId: _scenario.modeId,
      scenarioId: _scenario.id,
      level: _scenario.level.id,
      feedback: feedback,
      usedVoice: usedVoice,
    );

    // Move to next node if not repeat-after-me mode and not end
    if (!_repeatMode && !_currentNode.isEnd) {
      final nextNode = _scenario.nodes[feedback.nextNodeId] ??
          _scenario.nodes[_currentNode.defaultNextNodeId];
      if (nextNode != null && mounted) {
        setState(() {
          _currentNode = nextNode;
          _messages.add(
            ChatMessage(
              id: 'coach_${DateTime.now().microsecondsSinceEpoch}',
              isCoach: true,
              text: nextNode.aiText,
              tamilText: nextNode.aiTamilMeaning,
              timestamp: DateTime.now(),
              engineLabel: widget.controller.isTamilUi
                  ? 'ஆஃப்லைன் கிளை உரையாடல்'
                  : 'Offline Scripted',
            ),
          );
        });
        _speakCoach(nextNode.aiText, slow: false);
      }
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 160,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _openTamilHintSheet() {
    final isTa = widget.controller.isTamilUi;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.translate, color: cs.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      isTa ? 'தமிழ் விளக்கம் & குறிப்பு' : 'Tamil Explanation & Hint',
                      style: Theme.of(ctx).textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  isTa ? 'கேள்வியின் பொருள்:' : 'What the coach said:',
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(color: cs.primary),
                ),
                const SizedBox(height: 4),
                Text(_currentNode.aiTamilMeaning, style: Theme.of(ctx).textTheme.bodyLarge),
                const SizedBox(height: 12),
                Text(
                  isTa ? 'எப்படிப் பதிலளிக்கலாம்?' : 'How to reply:',
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(color: cs.primary),
                ),
                const SizedBox(height: 4),
                Text(
                  isTa ? _currentNode.hintTa : _currentNode.hintEn,
                  style: Theme.of(ctx).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    _currentNode.grammarNoteTa,
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(height: 1.45),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _speakCoach(_currentNode.aiText, slow: true);
                      },
                      icon: const Icon(Icons.slow_motion_video),
                      label: Text(isTa ? 'மெதுவாகக் கேட்க' : 'Listen Slowly'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openTamilHelperModal();
                      },
                      icon: const Icon(Icons.search),
                      label: Text(isTa ? 'தமிழில் தேட' : 'Tamil Helper'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openTamilHelperModal() {
    final isTa = widget.controller.isTamilUi;
    final queryCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final matches = FeedbackEngine.searchTamilHelper(queryCtrl.text);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              4,
              18,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SizedBox(
              height: 440,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isTa ? 'தமிழ் / Tanglish உதவி (ஆஃப்லைன்)' : 'Offline Tamil / Tanglish Helper',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: queryCtrl,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: isTa
                          ? 'தமிழ் / Tanglish (எ.கா. coffee, late, sandhegam)...'
                          : 'Type Tamil or Tanglish (e.g. epdi, late, help)...',
                    ),
                    onChanged: (_) => setModalState(() {}),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: matches.isEmpty
                        ? Center(
                            child: Text(
                              isTa
                                  ? 'இந்த வார்த்தை ஆஃப்லைன் அகராதியில் இல்லை.'
                                  : 'No offline match found for this word.',
                            ),
                          )
                        : ListView.separated(
                            itemCount: matches.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final m = matches[i];
                              return Card(
                                child: ListTile(
                                  title: Text(
                                    m.english,
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text('${m.tamil}\n${m.exampleEn}'),
                                  isThreeLine: true,
                                  trailing: IconButton(
                                    icon: const Icon(Icons.volume_up_outlined),
                                    onPressed: () => _speakCoach(m.exampleEn),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openScenarioPicker() {
    final isTa = widget.controller.isTamilUi;
    SkillLevel? filterLevel;
    String? filterModeId;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cs = Theme.of(ctx).colorScheme;
          final filtered = SpeakBridgeContent.scenarios.where((s) {
            if (filterLevel != null && s.level != filterLevel) return false;
            if (filterModeId != null && s.modeId != filterModeId) return false;
            return true;
          }).toList();

          // Group filtered scenarios by mode order from SpeakBridgeContent.modes
          final grouped = <CommunicationMode, List<ConversationScenario>>{};
          for (final mode in SpeakBridgeContent.modes) {
            final items = filtered.where((s) => s.modeId == mode.id).toList();
            if (items.isNotEmpty) {
              grouped[mode] = items;
            }
          }

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            builder: (ctx, scrollCtrl) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTa ? 'உரையாடல் காட்சியைத் தேர்ந்தெடுக்கவும்' : 'Switch Conversation Scenario',
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        // Level filter row
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: Text(isTa ? 'அனைத்தும்' : 'All Levels'),
                                selected: filterLevel == null,
                                onSelected: (_) => setModalState(() => filterLevel = null),
                              ),
                              const SizedBox(width: 6),
                              ...SkillLevel.values.map((lvl) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text(lvl.label(isTa)),
                                      selected: filterLevel == lvl,
                                      onSelected: (_) => setModalState(
                                        () => filterLevel = filterLevel == lvl ? null : lvl,
                                      ),
                                    ),
                                  )),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Mode filter row
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              FilterChip(
                                label: Text(isTa ? 'எல்லா பிரிவும்' : 'All Modes'),
                                selected: filterModeId == null,
                                onSelected: (_) => setModalState(() => filterModeId = null),
                              ),
                              const SizedBox(width: 6),
                              ...SpeakBridgeContent.modes.map((m) => Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: FilterChip(
                                      avatar: Icon(
                                        SpeakBridgeTheme.modeIcon(m.iconName),
                                        size: 15,
                                        color: Color(m.colorHex),
                                      ),
                                      label: Text(m.title(isTa)),
                                      selected: filterModeId == m.id,
                                      onSelected: (_) => setModalState(
                                        () => filterModeId = filterModeId == m.id ? null : m.id,
                                      ),
                                    ),
                                  )),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: grouped.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                isTa
                                    ? 'இந்த வடிகட்டலுக்கு காட்சிகள் இல்லை. வேறு நிலையைத் தேர்வு செய்யவும்.'
                                    : 'No scenarios match these filters. Try another level or mode.',
                                textAlign: TextAlign.center,
                                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                              ),
                            ),
                          )
                        : ListView(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            children: grouped.entries.map((entry) {
                              final mode = entry.key;
                              final modeColor = Color(mode.colorHex);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          SpeakBridgeTheme.modeIcon(mode.iconName),
                                          size: 16,
                                          color: modeColor,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          mode.title(isTa),
                                          style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                                                color: modeColor,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ...entry.value.map((s) {
                                      final selected = s.id == _scenario.id;
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 6),
                                        child: Card(
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(14),
                                            side: BorderSide(
                                              color: selected ? cs.primary : cs.outlineVariant,
                                              width: selected ? 1.5 : 1,
                                            ),
                                          ),
                                          child: ListTile(
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                            title: Text(
                                              s.title(isTa),
                                              style: const TextStyle(fontWeight: FontWeight.w700),
                                            ),
                                            subtitle: Text('${s.level.label(isTa)} • ${s.role(isTa)}'),
                                            trailing: selected
                                                ? Icon(Icons.check_circle, color: cs.primary)
                                                : Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
                                            onTap: () {
                                              Navigator.pop(ctx);
                                              _startScenario(s, speakGreeting: true);
                                            },
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    widget.controller.onAsrFinal = null;
    widget.controller.onAsrError = null;
    _pulseController.dispose();
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isTa = ctrl.isTamilUi;
    final cs = Theme.of(context).colorScheme;
    final mode = SpeakBridgeContent.modeById(_scenario.modeId);
    final modeColor = Color(mode.colorHex);

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        _syncPulseAnimation(ctrl.isListening);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              children: [
                // Scenario header bar
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: modeColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              SpeakBridgeTheme.modeIcon(mode.iconName),
                              color: modeColor,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _scenario.title(isTa),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_scenario.level.label(isTa)} • ${_scenario.role(isTa)}',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _openScenarioPicker,
                            icon: const Icon(Icons.swap_horiz, size: 18),
                            label: Text(isTa ? 'மாற்று' : 'Switch'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _MiniTag(
                            icon: Icons.account_tree_outlined,
                            label: isTa ? 'ஆஃப்லைன் கிளை உரையாடல்' : 'Scripted Offline Engine',
                          ),
                          FilterChip(
                            visualDensity: VisualDensity.compact,
                            label: Text(isTa ? 'மீண்டும் சொல்ல' : 'Repeat-After-Me'),
                            selected: _repeatMode,
                            onSelected: (v) => setState(() => _repeatMode = v),
                          ),
                          ActionChip(
                            visualDensity: VisualDensity.compact,
                            avatar: const Icon(Icons.restart_alt, size: 16),
                            label: Text(isTa ? 'மீண்டும்' : 'Restart'),
                            onPressed: () => _startScenario(_scenario, speakGreeting: true),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Voice error / offline fallback notice banner
                if (_voiceBannerMessage != null && _voiceBannerMessage!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, size: 18, color: Color(0xFFB45309)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _voiceBannerMessage!,
                            style: const TextStyle(color: Color(0xFF78350F), fontSize: 12.5),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close, size: 16, color: Color(0xFF78350F)),
                          onPressed: () => setState(() => _voiceBannerMessage = null),
                        ),
                      ],
                    ),
                  ),

                // Live conversation transcript
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final msg = _messages[index];
                      return _ChatBubble(
                        message: msg,
                        isTamilUi: isTa,
                        onReplay: () => _speakCoach(msg.text, slow: false),
                        onSlow: () => _speakCoach(msg.text, slow: true),
                        onPracticeSuggestion: (s) => _speakCoach(s, slow: true),
                        onTryAgain: () {
                          setState(() => _repeatMode = true);
                          _toggleMic();
                        },
                      );
                    },
                  ),
                ),

                // Live listening indicator + partial transcript
                if (ctrl.isListening)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        ScaleTransition(
                          scale: Tween<double>(begin: 0.9, end: 1.2).animate(_pulseController),
                          child: Icon(Icons.graphic_eq, color: cs.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            ctrl.partialTranscript.isNotEmpty
                                ? ctrl.partialTranscript
                                : (isTa
                                    ? 'கேட்டுக்கொண்டிருக்கிறேன்... மெதுவாகப் பேசுங்கள்'
                                    : 'Listening offline... speak whenever you are ready'),
                            style: TextStyle(
                              color: cs.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Optional Quick Reply Hints
                if (_showHints && _currentNode.quickReplies.isNotEmpty)
                  SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      itemCount: _currentNode.quickReplies.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final reply = _currentNode.quickReplies[i];
                        return ActionChip(
                          label: Text(reply, maxLines: 1, overflow: TextOverflow.ellipsis),
                          onPressed: () => _handleUserReply(reply, usedVoice: false),
                        );
                      },
                    ),
                  ),

                // Bottom voice + text input dock
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    border: Border(top: BorderSide(color: cs.outlineVariant)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          TextButton.icon(
                            onPressed: _openTamilHintSheet,
                            icon: const Icon(Icons.translate, size: 18),
                            label: Text(isTa ? 'தமிழ் விளக்கம்' : 'Tamil Hint'),
                          ),
                          TextButton.icon(
                            onPressed: () => setState(() => _showHints = !_showHints),
                            icon: Icon(
                              _showHints ? Icons.lightbulb : Icons.lightbulb_outline,
                              size: 18,
                            ),
                            label: Text(isTa ? 'மாதிரி பதில்' : 'Suggestions'),
                          ),
                          TextButton.icon(
                            onPressed: _openTamilHelperModal,
                            icon: const Icon(Icons.help_outline, size: 18),
                            label: Text(isTa ? 'உதவி' : 'Helper'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _textController,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (v) => _handleUserReply(v, usedVoice: false),
                              decoration: InputDecoration(
                                hintText: isTa
                                    ? 'ஆங்கிலத்தில் தட்டச்சு செய்யலாம்...'
                                    : 'Or type your English reply...',
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide.none,
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(color: cs.outlineVariant),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(color: cs.primary, width: 1.5),
                                ),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.send_rounded),
                                  onPressed: () =>
                                      _handleUserReply(_textController.text, usedVoice: false),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Primary Speak / STOP Button
                          GestureDetector(
                            onTap: _toggleMic,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ctrl.isListening ? const Color(0xFFDC2626) : cs.primary,
                                boxShadow: [
                                  BoxShadow(
                                    color: (ctrl.isListening
                                            ? const Color(0xFFDC2626)
                                            : cs.primary)
                                        .withValues(alpha: 0.32),
                                    blurRadius: ctrl.isListening ? 18 : 10,
                                    spreadRadius: ctrl.isListening ? 3 : 0,
                                  ),
                                ],
                              ),
                              child: Icon(
                                ctrl.isListening ? Icons.stop_rounded : Icons.mic_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (ctrl.isSpeaking)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: TextButton.icon(
                            onPressed: ctrl.stopSpeaking,
                            icon: const Icon(Icons.volume_off_outlined, size: 16),
                            label: Text(isTa ? 'குரலை நிறுத்து' : 'Stop Speaking'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MiniTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cs.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: cs.onSecondaryContainer),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: cs.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isTamilUi;
  final VoidCallback onReplay;
  final VoidCallback onSlow;
  final void Function(String suggestion) onPracticeSuggestion;
  final VoidCallback onTryAgain;

  const _ChatBubble({
    required this.message,
    required this.isTamilUi,
    required this.onReplay,
    required this.onSlow,
    required this.onPracticeSuggestion,
    required this.onTryAgain,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCoach = message.isCoach;
    final fb = message.feedback;

    final userBubbleBg = isDark ? const Color(0xFF134E4A) : SpeakBridgeTheme.primaryTeal;
    final userBubbleFg = Colors.white;

    return Align(
      alignment: isCoach ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: (MediaQuery.of(context).size.width * 0.88).clamp(240.0, 620.0),
        ),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCoach ? cs.surface : userBubbleBg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isCoach ? 4 : 18),
            bottomRight: Radius.circular(isCoach ? 18 : 4),
          ),
          border: isCoach ? Border.all(color: cs.outlineVariant) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isCoach && message.engineLabel != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.record_voice_over_outlined, size: 13, color: cs.primary),
                    const SizedBox(width: 4),
                    Text(
                      message.engineLabel!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
              ),
            if (!isCoach)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      message.usedVoice ? Icons.mic : Icons.keyboard_outlined,
                      size: 13,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      message.usedVoice
                          ? (isTamilUi ? 'நீங்கள் பேசியது' : 'You spoke')
                          : (isTamilUi ? 'நீங்கள் தட்டச்சு செய்தது' : 'You typed'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              message.text,
              style: TextStyle(
                color: isCoach ? cs.onSurface : userBubbleFg,
                fontSize: 15.5,
                fontWeight: isCoach ? FontWeight.w500 : FontWeight.w600,
                height: 1.4,
              ),
            ),
            if (isCoach && message.tamilText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                message.tamilText,
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 13.2,
                  height: 1.42,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    onPressed: onReplay,
                    icon: const Icon(Icons.volume_up_outlined, size: 16),
                    label: Text(isTamilUi ? 'கேட்க' : 'Replay'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    ),
                    onPressed: onSlow,
                    icon: const Icon(Icons.slow_motion_video, size: 16),
                    label: Text(isTamilUi ? 'மெதுவாக' : 'Slow'),
                  ),
                ],
              ),
            ],
            if (!isCoach && fb != null) ...[
              const SizedBox(height: 10),
              _FeedbackCard(
                feedback: fb,
                isTamilUi: isTamilUi,
                onListenSlowly: () => onPracticeSuggestion(fb.naturalSuggestion),
                onTryAgain: onTryAgain,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  final FeedbackResult feedback;
  final bool isTamilUi;
  final VoidCallback onListenSlowly;
  final VoidCallback onTryAgain;

  const _FeedbackCard({
    required this.feedback,
    required this.isTamilUi,
    required this.onListenSlowly,
    required this.onTryAgain,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (feedback.matchRatio.clamp(0.0, 1.0) * 100).round();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Phrase match (explicitly NOT an accent score)
          Row(
            children: [
              const Icon(Icons.tips_and_updates_outlined, size: 15, color: Colors.amberAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isTamilUi ? 'சொற்றொடர் பொருத்தம்' : 'Phrase match',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '$pct%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: feedback.matchRatio.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.amberAccent),
            ),
          ),

          // Matched words vs Try adding chips
          if (feedback.matchedWords.isNotEmpty || feedback.suggestedWords.isNotEmpty) ...[
            const SizedBox(height: 10),
            if (feedback.matchedWords.isNotEmpty) ...[
              Text(
                isTamilUi ? 'பொருந்திய சொற்கள்' : 'Matched words',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: feedback.matchedWords.take(6).map((w) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF059669).withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFF6EE7B7).withValues(alpha: 0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check, size: 12, color: Color(0xFFA7F3D0)),
                        const SizedBox(width: 3),
                        Text(
                          w,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
            if (feedback.suggestedWords.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                isTamilUi ? 'சேர்த்துப் பார்க்கவும்' : 'Try adding',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: feedback.suggestedWords.take(6).map((w) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD97706).withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFFCD34D).withValues(alpha: 0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add, size: 12, color: Color(0xFFFDE68A)),
                        const SizedBox(width: 2),
                        Text(
                          w,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ],

          // Natural English suggestion
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTamilUi ? 'இயல்பான ஆங்கிலம்' : 'Natural English',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  feedback.naturalSuggestion,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.8,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          // Tamil / English tip
          const SizedBox(height: 8),
          Text(
            isTamilUi ? feedback.feedbackTa : feedback.feedbackEn,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12.6,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isTamilUi ? feedback.confidenceNoteTa : feedback.confidenceNoteEn,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontSize: 11.5,
              height: 1.35,
            ),
          ),

          // 1-tap actions
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.amberAccent,
                  foregroundColor: const Color(0xFF451A03),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: onListenSlowly,
                icon: const Icon(Icons.slow_motion_video, size: 16),
                label: Text(
                  isTamilUi ? 'மெதுவாகக் கேட்க' : 'Listen Slowly',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.7)),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                ),
                onPressed: onTryAgain,
                icon: const Icon(Icons.mic_none, size: 16),
                label: Text(
                  isTamilUi ? 'மீண்டும் முயற்சி' : 'Try Again',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
