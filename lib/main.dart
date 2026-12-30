import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'data/speakbridge_content.dart';
import 'models/speakbridge_models.dart';
import 'services/native_bridge.dart';
import 'state/app_controller.dart';
import 'ui/screens/conversation_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/lessons_screen.dart';
import 'ui/screens/progress_screen.dart';
import 'ui/screens/vocabulary_screen.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(SpeakBridgeApp(
    controller: AppController(bridge: NativeBridge(inMemoryFallback: kIsWeb)),
  ));
}

class SpeakBridgeApp extends StatefulWidget {
  final AppController controller;

  const SpeakBridgeApp({super.key, required this.controller});

  @override
  State<SpeakBridgeApp> createState() => _SpeakBridgeAppState();
}

class _SpeakBridgeAppState extends State<SpeakBridgeApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.init();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final mode = widget.controller.themeMode == 'dark'
            ? ThemeMode.dark
            : widget.controller.themeMode == 'light'
                ? ThemeMode.light
                : ThemeMode.system;

        return MaterialApp(
          title: 'SpeakBridge',
          debugShowCheckedModeBanner: false,
          theme: SpeakBridgeTheme.light(),
          darkTheme: SpeakBridgeTheme.dark(),
          themeMode: mode,
          home: SpeakBridgeShell(controller: widget.controller),
        );
      },
    );
  }
}

class SpeakBridgeShell extends StatefulWidget {
  final AppController controller;

  const SpeakBridgeShell({super.key, required this.controller});

  @override
  State<SpeakBridgeShell> createState() => _SpeakBridgeShellState();
}

class _SpeakBridgeShellState extends State<SpeakBridgeShell> {
  int _selectedIndex = 0;
  ConversationScenario? _activeScenario;

  void _openScenario(ConversationScenario scenario) {
    setState(() {
      _activeScenario = scenario;
      _selectedIndex = 1;
    });
  }

  void _openMode(String modeId) {
    final matching = SpeakBridgeContent.scenarios.where((s) => s.modeId == modeId).toList();
    if (matching.isNotEmpty) {
      _openScenario(matching.first);
    } else {
      setState(() => _selectedIndex = 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isTa = ctrl.isTamilUi;

    final pages = [
      HomeScreen(
        controller: ctrl,
        onOpenScenario: _openScenario,
        onOpenMode: _openMode,
        onOpenDiagnostics: () => setState(() => _selectedIndex = 4),
      ),
      ConversationScreen(
        controller: ctrl,
        initialScenario: _activeScenario,
      ),
      LessonsScreen(controller: ctrl),
      VocabularyScreen(controller: ctrl),
      ProgressScreen(controller: ctrl),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.record_voice_over, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SpeakBridge',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                Text(
                  isTa ? 'ஆஃப்லைன் ஆங்கிலப் பயிற்சி' : 'Offline Voice Coach',
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              avatar: const Icon(Icons.translate, size: 16),
              label: Text(
                isTa ? 'EN' : 'தமிழ்',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: ctrl.toggleLanguage,
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) {
          if (i != 1 && ctrl.isListening) {
            ctrl.stopListening();
          }
          setState(() => _selectedIndex = i);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: isTa ? 'முகப்பு' : 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.mic_none_outlined),
            selectedIcon: const Icon(Icons.mic),
            label: isTa ? 'பேச' : 'Speak',
          ),
          NavigationDestination(
            icon: const Icon(Icons.school_outlined),
            selectedIcon: const Icon(Icons.school),
            label: isTa ? 'பாடங்கள்' : 'Lessons',
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: isTa ? 'சொற்கள்' : 'Words',
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_outlined),
            selectedIcon: const Icon(Icons.insights),
            label: isTa ? 'முன்னேற்றம்' : 'Progress',
          ),
        ],
      ),
    );
  }
}
