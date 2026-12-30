import 'package:material_ui/material_ui.dart';
import '../../data/speakbridge_content.dart';
import '../../state/app_controller.dart';
import '../theme.dart';

class ProgressScreen extends StatelessWidget {
  final AppController controller;

  const ProgressScreen({super.key, required this.controller});

  Future<void> _confirmReset(BuildContext context) async {
    final isTa = controller.isTamilUi;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isTa ? 'அனைத்து தரவையும் அழிக்கவா?' : 'Reset All Progress & Recordings?'),
        content: Text(
          isTa
              ? 'உங்கள் முடிக்கப்பட்ட பாடங்கள், விருப்பச் சொற்கள், பயிற்சி வரலாறு மற்றும் பதிவு செய்த குரல் கோப்புகள் அனைத்தும் இந்த சாதனத்தில் இருந்து நிரந்தரமாக அழிக்கப்படும்.'
              : 'This permanently deletes your completed lessons, favorite words, practice history, and local voice recordings from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isTa ? 'ரத்து' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: SpeakBridgeTheme.dangerRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isTa ? 'அழி' : 'Delete All'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteAllProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isTa
                ? 'அனைத்து முன்னேற்றமும் பதிவுகளும் அழிக்கப்பட்டன.'
                : 'All local progress and recordings have been deleted.'),
          ),
        );
      }
    }
  }

  String _speedLabel(double rate, bool isTa) {
    if (rate < 0.72) return isTa ? 'மிக மெதுவாக' : 'Very Slow';
    if (rate < 0.85) return isTa ? 'மெதுவாக' : 'Slow';
    if (rate < 1.0) return isTa ? 'இயல்பான வேகம்' : 'Natural';
    return isTa ? 'வேகமாக' : 'Brisk';
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final isTa = ctrl.isTamilUi;
        final cs = Theme.of(context).colorScheme;
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final caps = ctrl.capabilities;
        final revisions = ctrl.revisionSuggestions;
        final pct = (ctrl.lessonProgressRatio.clamp(0.0, 1.0) * 100).round();

        // Aggregate practiced mode breakdown from ctrl.history using SpeakBridgeContent.modeById
        final modeTotals = <String, int>{};
        final modeVoice = <String, int>{};
        for (final entry in ctrl.history) {
          modeTotals[entry.modeId] = (modeTotals[entry.modeId] ?? 0) + 1;
          if (entry.usedVoice) {
            modeVoice[entry.modeId] = (modeVoice[entry.modeId] ?? 0) + 1;
          }
        }
        final sortedModes = modeTotals.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final maxModeCount =
            sortedModes.isEmpty ? 1 : sortedModes.first.value.clamp(1, 999999);

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                Text(
                  isTa ? 'முன்னேற்றம் & அமைப்புகள்' : 'Progress & Offline Settings',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 14),

                // Stat Cards Grid (2x2 clean layout)
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.local_fire_department_outlined,
                        color: const Color(0xFFD97706),
                        value: '${ctrl.streakDays}',
                        label: isTa ? 'நாள் தொடர்' : 'Day Streak',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.menu_book_outlined,
                        color: cs.primary,
                        value: '${ctrl.completedLessonsCount}/${ctrl.totalLessonsCount}',
                        label: isTa ? 'பாடங்கள்' : 'Lessons Done',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.mic_none_outlined,
                        color: const Color(0xFF2563EB),
                        value: '${ctrl.voicePracticeCount}',
                        label: isTa ? 'குரல் பயிற்சி' : 'Voice Turns',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.bookmark_outline,
                        color: const Color(0xFF7C3AED),
                        value: '${ctrl.favoriteWordIds.length}',
                        label: isTa ? 'விருப்பச் சொற்கள்' : 'Saved Words',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Overall Learning Progress Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isTa ? 'கற்றல் முன்னேற்றம்' : 'Learning Progress',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: cs.primaryContainer,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$pct%',
                                style: TextStyle(
                                  color: cs.onPrimaryContainer,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: ctrl.lessonProgressRatio,
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isTa
                              ? 'மொத்தம் ${ctrl.history.length} பயிற்சி பதில்கள் இந்த சாதனத்தில் சேமிக்கப்பட்டுள்ளன.'
                              : '${ctrl.history.length} total practice turns saved locally on this device.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Visual Breakdown of Practiced Modes
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.bar_chart_rounded, color: cs.primary, size: 22),
                            const SizedBox(width: 8),
                            Text(
                              isTa ? 'பயிற்சி செய்த பிரிவுகள்' : 'Practiced Modes Breakdown',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (sortedModes.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: cs.outlineVariant.withValues(alpha: isDark ? 0.2 : 0.3),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              isTa
                                  ? 'உங்கள் முதல் உரையாடலைத் தொடங்குங்கள் — ஒவ்வொரு பிரிவிலும் எத்தனை முறை பயிற்சி செய்தீர்கள் என்று இங்கே காட்டப்படும்.'
                                  : 'Start your first role-play to see a visual breakdown of the communication modes you practice.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          )
                        else
                          ...sortedModes.map((entry) {
                            final mode = SpeakBridgeContent.modeById(entry.key);
                            final color = Color(mode.colorHex);
                            final total = entry.value;
                            final voice = modeVoice[entry.key] ?? 0;
                            final ratio = total / maxModeCount;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Icon(
                                          SpeakBridgeTheme.modeIcon(mode.iconName),
                                          size: 16,
                                          color: color,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          mode.title(isTa),
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      Text(
                                        isTa
                                            ? '$total முறை ($voice குரல்)'
                                            : '$total ${total == 1 ? "turn" : "turns"} ($voice voice)',
                                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                              color: cs.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 7,
                                      backgroundColor: color.withValues(alpha: isDark ? 0.16 : 0.12),
                                      valueColor: AlwaysStoppedAnimation<Color>(color),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),

                // Personalized Revision Section
                if (revisions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    isTa ? 'மீண்டும் பயிற்சி செய்ய வேண்டியவை' : 'Personalized Revision',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...revisions.map((r) {
                    final mode = SpeakBridgeContent.modeById(r.modeId);
                    final color = Color(mode.colorHex);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.refresh, color: color, size: 18),
                          ),
                          title: Text(
                            r.naturalSuggestion,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            isTa
                                ? '${mode.title(true)} • ${r.tamilFeedback}'
                                : '${mode.title(false)} • You said: "${r.userText}"',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            tooltip: isTa ? 'மெதுவாகக் கேட்க' : 'Listen Slowly',
                            icon: const Icon(Icons.slow_motion_video),
                            onPressed: () => ctrl.speakText(r.naturalSuggestion, slow: true),
                          ),
                        ),
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 14),

                // Offline Voice & Privacy Diagnostics
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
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
                              child: Icon(Icons.offline_pin_outlined, color: cs.primary, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isTa ? 'ஆஃப்லைன் குரல் & சாதன நிலை' : 'Offline Voice Diagnostics',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    isTa ? 'தனியுரிமை சரிபார்க்கப்பட்டது' : 'Privacy & engine status',
                                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                          color: cs.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: isTa ? 'புதுப்பி' : 'Refresh',
                              onPressed: ctrl.refreshCapabilities,
                              icon: const Icon(Icons.refresh, size: 20),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _DiagRow(
                          label: isTa ? 'இணைய அனுமதி (INTERNET)' : 'Internet Permission',
                          value: isTa ? 'இல்லை (முழு தனியுரிமை)' : 'None — Guaranteed Offline',
                          statusLabel: isTa ? 'பாதுகாப்பு' : 'Offline',
                          ok: !caps.hasInternetPermission,
                        ),
                        _DiagRow(
                          label: isTa ? 'உரையாடல் எஞ்சின்' : 'Conversation Engine',
                          value: isTa
                              ? 'ஆஃப்லைன் கிளை எஞ்சின் (AI அல்ல)'
                              : 'Offline Branching Engine (No LLM)',
                          statusLabel: isTa ? 'தயார்' : 'Ready',
                          ok: true,
                        ),
                        _DiagRow(
                          label: isTa ? 'ஆங்கிலம் ஆஃப்லைன் TTS' : 'Offline English TTS',
                          value: caps.hasOfflineEnglishTts
                              ? caps.englishVoices.join(', ')
                              : (isTa ? 'நிறுவப்படவில்லை' : 'Not installed on device'),
                          statusLabel: caps.hasOfflineEnglishTts
                              ? (isTa ? 'தயார்' : 'Ready')
                              : (isTa ? 'இல்லை' : 'Missing'),
                          ok: caps.hasOfflineEnglishTts,
                        ),
                        _DiagRow(
                          label: isTa ? 'தமிழ் ஆஃப்லைன் TTS' : 'Offline Tamil TTS',
                          value: caps.hasOfflineTamilTts
                              ? caps.tamilVoices.join(', ')
                              : (isTa ? 'இல்லை (உரை விளக்கம் இயங்கும்)' : 'Missing (text works)'),
                          statusLabel: caps.hasOfflineTamilTts
                              ? (isTa ? 'தயார்' : 'Ready')
                              : (isTa ? 'விருப்பம்' : 'Optional'),
                          ok: caps.hasOfflineTamilTts,
                        ),
                        _DiagRow(
                          label: isTa ? 'சாதன பேச்சு அறிதல் (ASR)' : 'On-Device Speech Recognition',
                          value: caps.onDeviceAsrAvailable
                              ? (isTa ? 'தயாராக உள்ளது' : 'Available on device')
                              : (isTa ? 'உரைப் பயிற்சி தயார்' : 'Unavailable (text fallback ready)'),
                          statusLabel: caps.onDeviceAsrAvailable
                              ? (isTa ? 'தயார்' : 'Ready')
                              : (isTa ? 'உரை' : 'Text Mode'),
                          ok: caps.onDeviceAsrAvailable,
                        ),
                        const Divider(),
                        Row(
                          children: [
                            Icon(Icons.memory_outlined, size: 17, color: cs.onSurfaceVariant),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Android ${caps.androidRelease} (API ${caps.apiLevel}) • ${caps.totalRamMb} MB${caps.isLowRamDevice ? " (Low-RAM)" : ""}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: ctrl.bridge.openTtsInstallSettings,
                              icon: const Icon(Icons.download_outlined, size: 17),
                              label: Text(isTa ? 'குரல் தொகுப்பு நிறுவு' : 'Install TTS Voices'),
                            ),
                            OutlinedButton.icon(
                              onPressed: ctrl.bridge.openVoiceInputSettings,
                              icon: const Icon(Icons.settings_voice_outlined, size: 17),
                              label: Text(isTa ? 'ஆஃப்லைன் ASR அமைப்பு' : 'Voice Input Settings'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Preferences
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTa ? 'மொழி, தீம் & வேகம்' : 'Language, Theme & Speech Speed',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(isTa ? 'தமிழ் இடைமுகம் (Tamil UI)' : 'Tamil Interface (தமிழ்)'),
                          subtitle: Text(
                            isTa ? 'ஆங்கிலத்திற்கு மாற்ற அணைக்கவும்' : 'Turn on for Tamil menus & tips',
                          ),
                          value: isTa,
                          onChanged: (v) => ctrl.setLanguage(v),
                        ),
                        const Divider(),
                        Text(
                          isTa ? 'நிறத் தீம் (Theme)' : 'Appearance',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: [
                            ButtonSegment(
                              value: 'light',
                              icon: const Icon(Icons.light_mode_outlined, size: 16),
                              label: Text(isTa ? 'வெளிச்சம்' : 'Light'),
                            ),
                            ButtonSegment(
                              value: 'dark',
                              icon: const Icon(Icons.dark_mode_outlined, size: 16),
                              label: Text(isTa ? 'இருள்' : 'Dark'),
                            ),
                            ButtonSegment(
                              value: 'system',
                              icon: const Icon(Icons.brightness_auto_outlined, size: 16),
                              label: Text(isTa ? 'தானியங்கி' : 'Auto'),
                            ),
                          ],
                          selected: {ctrl.themeMode},
                          onSelectionChanged: (s) => ctrl.setThemeMode(s.first),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isTa ? 'பேசும் வேகம்' : 'Coach Speech Speed',
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                            ),
                            Text(
                              '${ctrl.speechRate.toStringAsFixed(2)}× (${_speedLabel(ctrl.speechRate, isTa)})',
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: cs.primary,
                                  ),
                            ),
                          ],
                        ),
                        Slider(
                          value: ctrl.speechRate,
                          min: 0.55,
                          max: 1.15,
                          divisions: 12,
                          onChanged: ctrl.setSpeechRate,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Privacy & Data Controls
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.lock_outline, color: cs.primary),
                            const SizedBox(width: 8),
                            Text(
                              isTa ? 'தனியுரிமை & தரவு கட்டுப்பாடு' : 'Privacy & Data Controls',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _StorageChip(
                              icon: Icons.graphic_eq,
                              label: isTa
                                  ? 'குரல் பதிவுகள்: ${(caps.recordingsBytes / 1024).toStringAsFixed(1)} KB'
                                  : 'Recordings: ${(caps.recordingsBytes / 1024).toStringAsFixed(1)} KB',
                            ),
                            _StorageChip(
                              icon: Icons.storage_outlined,
                              label: isTa
                                  ? 'தரவுத்தளம்: ${(caps.databaseBytes / 1024).toStringAsFixed(1)} KB'
                                  : 'Local DB: ${(caps.databaseBytes / 1024).toStringAsFixed(1)} KB',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () async {
                                await ctrl.deleteRecordings();
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(isTa
                                          ? 'உள்ளூர் குரல் பதிவுகள் அழிக்கப்பட்டன.'
                                          : 'Local voice recordings deleted.'),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(isTa ? 'பதிவுகளை அழி' : 'Delete Recordings'),
                            ),
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                foregroundColor: const Color(0xFFB91C1C),
                              ),
                              onPressed: () => _confirmReset(context),
                              icon: const Icon(Icons.delete_forever_outlined, size: 18),
                              label: Text(isTa ? 'முன்னேற்றத்தை அழி' : 'Reset Progress'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Recent Practice History
                if (ctrl.history.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Text(
                    isTa ? 'சமீபத்திய பயிற்சி வரலாறு' : 'Recent Practice History',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ...ctrl.history.take(10).map((h) {
                    final mode = SpeakBridgeContent.modeById(h.modeId);
                    final color = Color(mode.colorHex);
                    final matchPct = (h.matchRatio.clamp(0.0, 1.0) * 100).round();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              h.usedVoice ? Icons.mic_none : Icons.keyboard_outlined,
                              color: color,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            h.userText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${mode.title(isTa)} • ${isTa ? "பரிந்துரை" : "Suggested"}: ${h.naturalSuggestion}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '$matchPct%',
                              style: TextStyle(
                                color: cs.onPrimaryContainer,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _MetricCard({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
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
          ],
        ),
      ),
    );
  }
}

class _StorageChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StorageChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: cs.outlineVariant.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: cs.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  final String label;
  final String value;
  final String statusLabel;
  final bool ok;

  const _DiagRow({
    required this.label,
    required this.value,
    required this.statusLabel,
    required this.ok,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeColor = ok ? const Color(0xFF059669) : const Color(0xFFD97706);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            ok ? Icons.check_circle_outline : Icons.info_outline,
            size: 18,
            color: badgeColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: badgeColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
