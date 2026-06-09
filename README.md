# Pomodoro Pro AI

A premium macOS-native Pomodoro timer with AI-powered task breakdown and professional data visualization.

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Language | Swift 6.0 |
| UI | SwiftUI |
| Data | SwiftData |
| Concurrency | async/await + Actor |
| Min Deployment | macOS 14.0 (Sonoma) |
| Architecture | Apple Silicon (arm64) |

**Zero third-party dependencies.** All Apple native frameworks.

## Project Structure

```
PomodoroProAI/
├── App/                        # @main entry + global config
│   ├── PomodoroProAIApp.swift
│   └── AppConfiguration.swift
├── Models/                     # SwiftData models
│   ├── PomodoroTask.swift
│   ├── FocusRecord.swift
│   ├── DailyStats.swift
│   └── Achievement.swift
├── Core/
│   ├── Timer/                  # Timer engine + state machine
│   │   ├── TimerEngine.swift
│   │   ├── TimerState.swift
│   │   └── PomodoroSession.swift
│   ├── Notification/
│   │   └── NotificationService.swift
│   ├── Audio/
│   └── Analytics/
├── Features/
│   ├── Timer/                  # Main timer UI + ViewModel
│   ├── MenuBar/                # Menu bar extra
│   ├── Tasks/                  # Task CRUD
│   ├── Dashboard/              # Dashboard (Phase 2)
│   ├── Statistics/             # Charts + heatmap (Phase 2)
│   ├── WhiteNoise/             # White noise player (Phase 2)
│   ├── AI/                     # OpenAI integration (Phase 3)
│   ├── Achievements/           # Achievement system (Phase 3)
│   └── Settings/               # Preferences
├── Components/                 # Reusable UI components
├── Services/                   # API + export services
└── Resources/
    ├── Assets.xcassets/
    ├── Localizable.xcstrings
    ├── Info.plist
    └── Sounds/
```

## Setup in Xcode

1. **Create new Xcode project:**
   - File → New → Project → macOS → App
   - Product Name: `Pomodoro Pro AI`
   - Interface: SwiftUI
   - Language: Swift
   - Minimum Deployment: macOS 14.0

2. **Add source files:**
   - Delete the default `ContentView.swift` and `Pomodoro_Pro_AIApp.swift`
   - Drag the entire `PomodoroProAI/` source tree into Xcode
   - Ensure "Create groups" is selected
   - Add to target: `Pomodoro Pro AI`

3. **Configure build settings:**
   - Architectures: `arm64` (Apple Silicon only)
   - Swift Language Version: Swift 6
   - Enable Strict Concurrency Checking: Complete

4. **Configure Info.plist:**
   - Replace the generated `Info.plist` with `Resources/Info.plist`

5. **Configure entitlements:**
   - Add `PomodoroProAI.entitlements` with App Sandbox enabled
   - Enable: Outgoing Network Connections (for OpenAI API)

6. **Build & Run:** ⌘R

## Phase 1 (MVP) — Implemented

- [x] TimerEngine with full state machine
- [x] MenuBarExtra with dynamic label
- [x] TimerView with CircularProgressView
- [x] SwiftData models (4 models, CRUD)
- [x] TaskListView with drag-to-reorder
- [x] NotificationService with interactive actions
- [x] SettingsView with @AppStorage persistence

## Phase 2 — Implemented (Core Enhancements)

- [x] FocusOverlayView (full-screen focus mode)
- [x] StatisticsView + HeatmapView + TrendChartView
- [x] WhiteNoise player (AVAudioEngine)
- [x] DashboardView

## Phase 3 — Implemented (Advanced)

- [x] AIAssistantView + AIService
- [x] AchievementsView with unlock animations
- [x] ReportService (Markdown/PDF export)
- [x] ExportService (CSV/JSON)

## Localization

Supports English (en) and Simplified Chinese (zh-Hans).
All user-facing strings use `String(localized:)` with entries in `Localizable.xcstrings`.

## License

Proprietary. All rights reserved.
