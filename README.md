# VoxBrief

**VoxBrief** is a **Local-First, \$0-cost** Flutter mobile application that turns quick voice notes—ideas, meetings, or braindumps—into structured transcripts, executive summaries, key points, and actionable to-do checklists using free-tier Cloud AI.

---

## Key Features

- **1-Tap Voice Recording:** Compressed local `.m4a` (AAC-LC, 16kHz mono) audio recording with live timer, animated waveform, pause/resume, and cancel cleanup.
- **Automatic AI Transcription & Extraction (BYOK):**
  - **Google Gemini Flash** (1-step multimodal audio-to-JSON).
  - **Groq** (`whisper-large-v3-turbo` for speech-to-text + selectable Llama/LLM for summarization & task extraction).
  - Automatically detects the spoken language (including mixed Indonesian/English code-switching).
  - **Test Connect & Dynamic Model Picker:** Validate your API key and choose from live available models directly in Settings.
- **Local-First SQLite Storage (`drift`):** All recordings, transcripts, summaries, and tasks are stored locally on-device with zero backend or cloud storage fees.
- **Interactive To-Do Management:**
  - View and check off AI-extracted action items with priority levels (`High`, `Medium`, `Low`) and due-date hints.
  - Add, edit, or delete tasks manually from both the note detail view and the **All Tasks** tab.
- **Real Audio Playback (`just_audio`):** Play back recorded voice notes with an interactive seek bar and real duration tracking.
- **Markdown Export & Share:** Copy or share any voice brief as clean formatted Markdown.
- **Responsive & Accessible UI:** Portrait-locked layout adapted for small phones, standard phones, and tablets, supporting both Light and Dark system themes.

---

## Architecture (\$0 Cost & Clean Architecture + BLoC)

VoxBrief follows **Clean Architecture** (`domain`, `data`, `presentation`) with **BLoC** state management and **GetIt** dependency injection:

```mermaid
flowchart TD
    A["Voice Recording (.m4a)"] --> B["Local File System"]
    A --> C["Drift SQLite Database"]
    C --> D{"Internet & API Key?"}
    D -- "No" --> E["Pending / Retry Queue"]
    D -- "Yes" --> F["AI Provider (BYOK)"]
    F -->|"Primary"| G["Google Gemini Flash"]
    F -->|"Alternative"| H["Groq (Whisper + LLM)"]
    G --> I["Structured JSON"]
    H --> I
    I --> C
```

### Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter (Dart) |
| **State Management** | `flutter_bloc`, `equatable` |
| **Dependency Injection** | `get_it` |
| **Navigation** | `go_router` |
| **Local Database** | `drift`, `drift_flutter` (SQLite) |
| **Audio** | `record`, `just_audio`, `permission_handler` |
| **Networking & Security** | `dio`, `flutter_secure_storage` |
| **UI & Sharing** | `material_ui`, `flutter_svg`, `share_plus` |

---

## Project Structure

```text
lib/
├── core/
│   ├── database/          # Drift SQLite schema & generated code
│   ├── di/                # GetIt dependency registration
│   ├── error/             # Sealed Failure types
│   ├── monetization/      # Swappable EntitlementService abstraction
│   ├── router/            # GoRouter routes
│   ├── theme/             # Light & Dark Material 3 themes
│   ├── utils/             # Result<T>, formatters, responsive helpers
│   └── widgets/           # Shared UI components (CurvedYellowHeader)
└── features/
    ├── notes/             # Domain, Data (Drift + Gemini/Groq), BLoC & Pages
    ├── recorder/          # Audio recording BLoC & animated bottom sheet
    └── settings/          # BYOK API key management, Test Connect & model picker
```

---

## Getting Started

1. **Clone the repository:**
   ```bash
   git clone https://github.com/irfan246/VoxBrief.git
   cd VoxBrief
   ```
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Run static analysis & tests:**
   ```bash
   flutter analyze
   flutter test
   ```
4. **Run on Android / iOS:**
   ```bash
   flutter run
   ```
5. **Configure AI Provider (Free):**
   - Open the **Settings** tab in the app.
   - Choose **Gemini Flash** (get a free key at Google AI Studio) or **Groq** (free tier at GroqCloud).
   - Paste your API key, tap **Test Connect**, and select your preferred model from the dropdown.

---

## Building Release APK

```bash
flutter build apk --release
```
Output: `build/app/outputs/flutter-apk/app-release.apk`
