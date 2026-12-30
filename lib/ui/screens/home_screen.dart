import 'package:material_ui/material_ui.dart';
import '../../data/speakbridge_content.dart';
import '../../models/speakbridge_models.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

class HomeScreen extends StatelessWidget {
  final AppController controller;
  final void Function(ConversationScenario scenario) onOpenScenario;
  final void Function(String modeId) onOpenMode;
  final VoidCallback onOpenDiagnostics;

  const HomeScreen({
    super.key,
    required this.controller,
    required this.onOpenScenario,
    required this.onOpenMode,
    required this.onOpenDiagnostics,
  });

  void _openModeScenarioPicker(
    BuildContext context,
    CommunicationMode mode,
    List<ConversationScenario> scenarios,
  ) {
    final isTa = controller.isTamilUi;
    final selectedLevel = controller.selectedLevel;
    final modeColor = Color(mode.colorHex);

    // Sort so scenarios matching the learner's selected level appear first.
    final sorted = [...scenarios]..sort((a, b) {
        final aMatch = a.level == selectedLevel ? 0 : 1;
        final bMatch = b.level == selectedLevel ? 0 : 1;
        if (aMatch != bMatch) return aMatch - bMatch;
        return a.level.index.compareTo(b.level.index);
      });

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: modeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        SpeakBridgeTheme.modeIcon(mode.iconName),
                        color: modeColor,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mode.title(isTa),
                            style: Theme.of(ctx).textTheme.titleMedium,
                          ),
                          Text(
                            isTa
                                ? '${sorted.length} உரையாடல் காட்சிகள் • நிலையைத் தேர்வு செய்யவும்'
                                : '${sorted.length} role-play scenarios • Pick your level',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: sorted.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, index) {
                      final scenario = sorted[index];
                      final isYourLevel = scenario.level == selectedLevel;
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: isYourLevel
                                ? cs.primary.withValues(alpha: 0.65)
                                : cs.outlineVariant,
                            width: isYourLevel ? 1.4 : 1,
                          ),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.pop(ctx);
                            onOpenScenario(scenario);
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          _PillBadge(
                                            label: scenario.level.label(isTa),
                                            color: isYourLevel ? cs.primary : cs.onSurfaceVariant,
                                            bgColor: isYourLevel
                                                ? cs.primaryContainer
                                                : cs.outlineVariant.withValues(alpha: 0.45),
                                          ),
                                          if (isYourLevel)
                                            _PillBadge(
                                              label: isTa ? 'உங்கள் நிலை' : 'Your Level',
                                              color: const Color(0xFF047857),
                                              bgColor: const Color(0xFFD1FAE5),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        scenario.title(isTa),
                                        style: Theme.of(ctx).textTheme.titleSmall,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        scenario.role(isTa),
                                        style: Theme.of(ctx).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.play_circle_outline,
                                  color: isYourLevel ? cs.primary : cs.onSurfaceVariant,
                                  size: 26,
                                ),
                              ],
                            ),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isTa = controller.isTamilUi;
        final cs = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final daily = SpeakBridgeContent.dailyChallenge(DateTime.now());
        final dailyMode = SpeakBridgeContent.modeById(daily.modeId);
        final caps = controller.capabilities;
        final selectedLevel = controller.selectedLevel;
        final matchingLevelScenarios = SpeakBridgeContent.scenarios
            .where((s) => s.level == selectedLevel)
            .length;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                // Offline & Privacy Pill
                InkWell(
                  onTap: onOpenDiagnostics,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: cs.primaryContainer.withValues(alpha: isDark ? 0.45 : 0.65),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.primary.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.shield_outlined, size: 16, color: cs.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            isTa
                                ? 'முழுமையான ஆஃப்லைன் • இணையம் தேவையில்லை • குரல் சாதனத்திலேயே'
                                : '100% Offline • No Internet Permission • Audio Stays on Device',
                            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: cs.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        Icon(
                          caps.onDeviceAsrAvailable || caps.hasOfflineEnglishTts
                              ? Icons.check_circle_outline
                              : Icons.info_outline,
                          size: 18,
                          color: cs.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Stats Summary Row
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.local_fire_department_outlined,
                        color: const Color(0xFFD97706),
                        value: '${controller.streakDays}',
                        label: isTa ? 'நாள் தொடர்' : 'Day Streak',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.menu_book_outlined,
                        color: cs.primary,
                        value: '${controller.completedLessonsCount}/${controller.totalLessonsCount}',
                        label: isTa ? 'பாடங்கள்' : 'Lessons',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.mic_none_outlined,
                        color: const Color(0xFF2563EB),
                        value: '${controller.voicePracticeCount}',
                        label: isTa ? 'குரல் பயிற்சி' : 'Voice Turns',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Daily Voice Challenge Hero Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? const [Color(0xFF115E59), Color(0xFF0F766E)]
                          : const [Color(0xFF0F766E), Color(0xFF0D9488)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F766E).withValues(alpha: isDark ? 0.3 : 0.22),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isTa ? 'இன்றைய குரல் சவால்' : 'DAILY VOICE CHALLENGE',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const Spacer(),
                          const Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 20),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        daily.title(isTa),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _HeroChip(
                            icon: SpeakBridgeTheme.modeIcon(dailyMode.iconName),
                            label: dailyMode.title(isTa),
                          ),
                          _HeroChip(
                            icon: Icons.signal_cellular_alt,
                            label: daily.level.label(isTa),
                          ),
                          _HeroChip(
                            icon: Icons.timer_off_outlined,
                            label: isTa ? 'நேரக் கட்டுப்பாடு இல்லை' : 'No timer',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Quick "How it works" offline note
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.offline_bolt_outlined, color: Colors.amberAccent, size: 17),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isTa
                                    ? 'செயல்முறை: 1) கேளுங்கள் → 2) பேசுங்கள் / தட்டச்சு செய்யுங்கள் → 3) தமிழ் வழிகாட்டல் (100% ஆஃப்லைன்)'
                                    : 'How it works: 1) Listen → 2) Speak or type → 3) Instant bilingual coaching (100% offline)',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.94),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0F766E),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                        ),
                        onPressed: () => onOpenScenario(daily),
                        icon: const Icon(Icons.mic),
                        label: Text(
                          isTa ? 'பேசத் தொடங்குங்கள்' : 'Start Speaking',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Level Selector
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isTa ? 'உங்கள் நிலை (Level)' : 'Your Learning Level',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      isTa
                          ? '$matchingLevelScenarios காட்சிகள்'
                          : '$matchingLevelScenarios scenarios',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: cs.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: SkillLevel.values.map((level) {
                    final selected = selectedLevel == level;
                    return ChoiceChip(
                      label: Text(level.label(isTa)),
                      selected: selected,
                      onSelected: (_) => controller.setLevel(level),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 22),

                // Communication Modes Header
                Text(
                  isTa ? 'பயிற்சி பிரிவுகள் (7 வகைகள்)' : 'Communication Modes',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  isTa
                      ? 'பிரிவைத் தட்டி ஆரம்பம் / இடைநிலை / மேம்பட்ட காட்சியைத் தேர்ந்தெடுக்கவும்.'
                      : 'Tap any mode to pick Beginner, Intermediate, or Advanced role-plays offline.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),

                // All 7 Communication Modes
                ...SpeakBridgeContent.modes.map((mode) {
                  final scenarios = SpeakBridgeContent.scenarios
                      .where((s) => s.modeId == mode.id)
                      .toList();
                  final matchingForLevel =
                      scenarios.where((s) => s.level == selectedLevel).toList();
                  final color = Color(mode.colorHex);
                  final hasMultiple = scenarios.length > 1;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(
                          color: matchingForLevel.isNotEmpty
                              ? color.withValues(alpha: isDark ? 0.55 : 0.4)
                              : cs.outlineVariant,
                          width: matchingForLevel.isNotEmpty ? 1.3 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () {
                          if (scenarios.length > 1) {
                            _openModeScenarioPicker(context, mode, scenarios);
                          } else if (scenarios.length == 1) {
                            onOpenScenario(scenarios.first);
                          } else {
                            onOpenMode(mode.id);
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: isDark ? 0.2 : 0.13),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  SpeakBridgeTheme.modeIcon(mode.iconName),
                                  color: color,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mode.title(isTa),
                                      style: Theme.of(context).textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      mode.desc(isTa),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                    if (scenarios.isNotEmpty) ...[
                                      const SizedBox(height: 7),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          _PillBadge(
                                            label: isTa
                                                ? '${scenarios.length} காட்சிகள்'
                                                : '${scenarios.length} ${scenarios.length == 1 ? "scenario" : "scenarios"}',
                                            color: cs.onSurfaceVariant,
                                            bgColor: cs.outlineVariant.withValues(alpha: 0.4),
                                          ),
                                          if (matchingForLevel.isNotEmpty)
                                            _PillBadge(
                                              label: isTa
                                                  ? '${selectedLevel.label(true)} தயார்'
                                                  : '${selectedLevel.label(false)} match',
                                              color: color,
                                              bgColor: color.withValues(alpha: isDark ? 0.2 : 0.12),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                hasMultiple ? Icons.unfold_more : Icons.chevron_right,
                                color: cs.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _HeroChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;

  const _PillBadge({
    required this.label,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.25,
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
