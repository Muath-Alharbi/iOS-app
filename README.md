# Steady: a private habit recovery coach for iOS

Steady is a native SwiftUI app for personal use. It helps you manage urges, reduce pornography exposure, change compulsive masturbation habits on your own terms, and build steadier routines. It's built on evidence-informed techniques: CBT, ACT, habit-loop analysis, implementation intentions (If–Then plans), urge surfing, stimulus control, and relapse prevention.

> Steady is a self-management tool, not a medical device or a replacement for professional care. It treats masturbation as a normal behavior that isn't harmful in itself, avoids shame, and makes no claims about hormones, "dopamine resets", or guaranteed recovery.

## Requirements

- Xcode 16 or newer (the project uses Xcode 16's folder-synchronized project format)
- iOS 18.0+ (iPhone and iPad)
- Swift 6 language mode with complete concurrency checking

## Running it

1. Open `Steady.xcodeproj`.
2. Select the **Steady** target → *Signing & Capabilities* → choose your personal team. Change the bundle ID (`com.personal.steady`) if needed.
3. Run on a device or simulator (⌘R). Face ID can be simulated via *Features → Face ID* in the Simulator.
4. Debug builds have **Settings → Developer → Load sample data**, which adds about six weeks of realistic entries so you can try Insights right away. This code isn't compiled into Release builds.

Tests: ⌘U in Xcode, or

```sh
xcodebuild test -project Steady.xcodeproj -scheme Steady -destination 'platform=iOS Simulator,name=iPhone 16'
```

If your Xcode can't open the project, regenerate it with [XcodeGen](https://github.com/yonaskolb/XcodeGen): `xcodegen` (uses `project.yml`).

## Architecture

MVVM with a pure analytics core:

```
Steady/
├── App/            Entry point, root view (lock gate, privacy cover, tabs), router, preview support
├── Models/         SwiftData @Model classes, domain enums, settings value types
├── Analytics/      Pure Swift (Foundation only): snapshots, streaks, period stats, trigger engine
├── Content/        Motivational messages, urge-surfing script, learning library with references
├── Persistence/    Local store setup, data access, JSON export, Debug sample data
├── Services/       AppSettings (UserDefaults), App Lock (LocalAuthentication), local notifications
├── ViewModels/     @MainActor @Observable view models, one per feature flow
├── Design/         Theme tokens (dark-first palette), button styles, card modifier
├── Components/     Reusable views: intensity picker, chips, flow layout, rings, stat tiles
└── Views/          Home, Urge, CheckIn, Plans, Reflection, Insights, Night, Learn, Settings, Onboarding
SteadyTests/        Swift Testing suites for streaks, analytics, trigger detection, and content rules
```

- **Data flow:** views read raw records with `@Query`. View models turn them into `Sendable` snapshots and pass those to the analytics layer, which has no SwiftUI or SwiftData dependency and is fully unit-tested. View models also handle mutations through `RecordStore`.
- **Streaks are derived, never stored.** A day counts against your goal only when your own logs say so: a setback reflection, viewing pornography (if that's a goal), or masturbation beyond your chosen goal. Missing logs never break a streak, and a setback never deletes history.

## Features

| Area | What's there |
| --- | --- |
| **Home** | Current run with a ring toward your milestone; aligned days that never reset; longest run; "progress beyond the streak" (aligned days over the last 7, urges let pass, intensity vs. last week, coping skills, wind-down nights); daily checklist; 7-day intensity chart; sleep routine status; daily message; optional discreet mode that blurs the numbers |
| **Manage Urges** | Guided flow: rate intensity 0–10 → trigger (boredom, stress, loneliness, before sleeping, sexual content, automatic habit, other) and optional location → choose a tool: 10-minute guided **urge surfing** (phased script, paced 4/6 breathing, mid-way re-rating, haptics), slow breathing, alternatives, or a matching If–Then plan → alternative actions (leave the room, walk, read, journal, short workout…) → non-judgmental outcome → summary. If you acted on the urge, the app offers a short reflection. |
| **Tracker** | Daily check-in: sleep, exercise, stress, pornography exposure (none / encountered & closed / viewed), optional private masturbation count, coping strategies used, note. Editable history. |
| **Insights** | Week / month / 3-month summaries, Swift Charts for urges per day by outcome, intensity trend, triggers, time of day, sleep, and a sleep-vs-intensity scatter. Pattern cards come from the rule-based **TriggerAnalysisEngine**. |
| **Trigger intelligence** | Rules for most frequent trigger, bedtime or time-of-day clustering, most difficult weekday (normalized by occurrences), sleep ↔ urges, stress ↔ urges, exercise ↔ urges, common locations, coping effectiveness, setback triggers, and week-over-week trend. Each rule needs a minimum amount of data, states its basis, and labels correlations as such. |
| **Night Routine** | Customizable timeline (defaults: 60 min stop entertainment, 30 min phone away, 15 min hygiene, bedtime), live "now" step, check-off, 7-evening history, calm sleep screen with breathing and an "I'm feeling an urge" exit. |
| **If–Then plans** | Create, edit, pause, and delete plans, with templates per trigger. Plans are surfaced during urge sessions and their use is counted. |
| **Reflection** | Guided setback or close-call flow: what came before → thoughts and feelings (CBT chain) → plan adjustment (optionally creates an If–Then plan) → restart with kind words. Your aligned-day total is shown so nothing feels erased. Also free journaling with ACT/CBT prompts. |
| **Learn** | Nine short explainers (habits, environment, urge surfing, If–Then planning, CBT, ACT, sleep, relapse prevention, personal goals vs. clinical concerns), each with takeaways, an exercise, and peer-reviewed references (DOIs) or clinical sources (ICD-11). |
| **Settings** | Goals (avoid pornography; masturbation: not tracked / take a break / reduce to N per week; milestone; start date), checklist editor, routine editor, reminders, App Lock, discreet mode, backup exclusion, appearance, export, delete all, About and getting help. |

## Privacy

- **Local-first:** SwiftData store in Application Support with `completeUnlessOpen` file protection and **CloudKit explicitly disabled**.
- **No account, no analytics, no ads, no third-party code, no network requests.** The only links are reference URLs you tap yourself.
- **App Lock:** Face ID / Touch ID / Optic ID with passcode fallback, required on launch and after backgrounding (immediately, 1 min, or 5 min). A privacy cover hides content in the app switcher.
- **Discreet notifications:** local only, neutral text ("A quiet moment to check in with yourself."), and a hidden-preview placeholder. User-written step titles are never put in notifications.
- **Backups:** the store is excluded from iCloud and computer backups by default (toggle in Settings).
- **Export & delete:** a full JSON export via the Files sheet, and a two-step permanent delete that also clears preferences and pending reminders.

## Testing

`SteadyTests` uses Swift Testing (40 tests) and covers:

- streak math, including the reduce-per-week goal, incidental exposure not counting, history surviving setbacks, and rolling windows
- period aggregation and daily series
- every trigger-analysis rule, including minimum-data guards and correlation caveats
- content guards: the urge-surfing script fits 10 minutes, every article has references, and encouragement or educational text contains no shame language or unsupported physiological claims

The analytics, content, and settings layers depend only on Foundation, so they also compile and pass under Swift 6 on Linux. `.github/workflows/ios.yml` builds the full app and runs the tests on a macOS runner on every push.
