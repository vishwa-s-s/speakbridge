# SpeakBridge

**SpeakBridge** is an offline-first Tamil-to-English voice communication app built with **Flutter** and a **native Kotlin Android bridge**. It is designed specifically for Tamil-speaking learners who want practical, two-way English speaking practice **without cloud AI APIs, internet-based speech recognition, subscriptions, or online translation**.

## Highlights

- **100% Offline Privacy:** `android.permission.INTERNET` is intentionally omitted from `AndroidManifest.xml`. Only `RECORD_AUDIO` is requested transparently at runtime.
- **Native Android Voice Bridge:**
  - Offline Text-to-Speech (`TextToSpeech` with `KEY_FEATURE_NETWORK_SYNTHESIS = "false"`) preferring installed offline `en-IN` voices, plus slow speech (`0.62×`) and custom speed control.
  - On-device Speech Recognition (`SpeechRecognizer.createOnDeviceSpeechRecognizer` on Android 12+ with `EXTRA_PREFER_OFFLINE = true`).
  - Optional app-private local recording/playback (`MediaRecorder` / `MediaPlayer`) for self-comparison, with one-tap deletion.
  - Local SQLite persistence (`speakbridge.db`) for settings, completed lessons, favorite words, practice history, and streaks.
- **Rich Offline Content (Scripted Branching Engine):**
  - **7 Communication Modes** × 2 scenarios (**14 multi-turn branching role-plays**) across Beginner, Intermediate, and Advanced levels.
  - **20 Tamil → Natural English Lessons** contrasting literal translation traps with natural phrasing, grammar notes in Tamil, and interactive **Quick Check** quizzes.
  - **40 Bilingual Vocabulary Items** with Tanglish search, favorites, usage tips, and an active-recall **Flashcards** mode (`Got it` / `Review again`).
  - **9 Pronunciation Exercises** tailored for Tamil speakers — explicitly respecting Indian English accents with no fake phoneme scoring.
- **Supportive Coaching Engine (`FeedbackEngine`):**
  - Detects 14 common Tamil-to-English literal-trap patterns (`myself <name>`, `passed out`, `yesterday night`, `do the needful`, `revert back`, `I am having`, `return back`, `discuss about`, `explain me`, `one of my friend`, `very good morning`, `more better`, `didn't went`, `am agree`).
  - Suggests polite framing upgrades, praises natural connectors, and displays **Matched words** vs **Try adding** chips alongside a transparent **Phrase match** bar.
- **Bilingual Material 3 UI:** Full Tamil (`தமிழ்`) and English interface toggle, Light/Dark/Auto themes, responsive mobile & web layouts, and Offline Voice Diagnostics.

## Build & Run

```bash
# Install dependencies & analyze
flutter pub get
flutter analyze

# Run unit & widget tests (36 tests)
flutter test

# Build Android release APK
flutter build apk --release

# Build Web preview
flutter build web --release
```

## Notes

- On **Android**, if an offline English or Tamil voice pack is not yet installed on the device, SpeakBridge explains the limitation and provides direct links to Android's one-time offline voice/language setup while keeping text-based practice available.
- On **Web**, native Android offline TTS/ASR and SQLite APIs are unavailable, so SpeakBridge runs in interactive in-memory mode for browsing lessons, flashcards, quizzes, and text conversation practice.
