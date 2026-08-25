# Courtside 🏀

A live game card for a fictional basketball matchup: mock realtime data
streamed through `AsyncStream`, folded by a pure reducer, rendered in
SwiftUI — rolling score digits, a play-by-play ticker, a momentum strip,
and a live player head-to-head that expands on its own in crunch time.
Every game ends the way the best ones do: **on a buzzer-beater.**

![Demo — the closing minutes and the buzzer-beater](docs/demo.gif)

Built by [Eugene Mammie](https://github.com/emammie) as a focused work
sample for a live-sports product team.

## Run it

Requires Xcode 16+ and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`); the demo-recording script additionally needs
ffmpeg (`brew install ffmpeg`).

```sh
xcodegen generate        # creates Courtside.xcodeproj (generated, gitignored)
open Courtside.xcodeproj # run the Courtside scheme on an iPhone simulator
```

Tests (no simulator needed — the engine is platform-independent):

```sh
cd CourtsideKit && swift test
```

Fast-forward a game while developing (Debug builds only, clamped):

```sh
SIMCTL_CHILD_COURTSIDE_SPEED=30 xcrun simctl launch booted com.eugenemammie.Courtside
```

## Architecture

```
┌──────────────────┐  AsyncStream<GameEvent>  ┌───────────────┐  @Observable  ┌──────────────┐
│  GameSimulator   │ ───────────────────────▶ │ GameViewModel │ ─────────────▶│ SwiftUI views │
│ (script playback)│                          │ (folds events)│               │  (game card)  │
└──────────────────┘                          └───────────────┘               └──────────────┘
         ▲
  GameScript.generate(seed:)   ← deterministic: same seed, same game
```

Two SwiftPM targets with a strict dependency rule:

- **CourtsideEngine** — entities, the event vocabulary, a seeded RNG, the
  script generator, the stream playback, and the pure reducer. No UI, no
  networking, and deliberately **no Foundation** — the whole engine runs
  and tests anywhere Swift does.
- **CourtsideUI** — the game card, ticker, momentum strip, head-to-head,
  and celebration overlay. Depends on the engine; never the reverse.

### Design decisions worth reading

- **The UI depends on a boundary, not a feed.** `GameEventSource` is a
  one-method protocol; `GameSimulator` is just one implementation. A real
  SSE or WebSocket feed slots in without touching a view.
- **Script and playback are separate concerns.** `GameScript.generate`
  produces the entire game as pure data — synchronously, deterministically
  (SplitMix64, seeded). `GameSimulator` only adds time. That split is why
  the interesting guarantees are unit-testable without a single `await`.
- **One reducer, one write path.** `GameState.apply(event)` is the only
  mutation point — every stored property's setter is non-public, so an
  outside write like `state.home.score += 2` simply doesn't compile — and
  every game rule (assist credit, quarter rollover, crunch-time window,
  the recorded game-winner) is a test against a value type.
- **Structured concurrency end to end.** The view consumes the stream in
  `.task {}`; when the view disappears, SwiftUI cancels the task, the
  stream terminates, and `onTermination` cancels the producer. No manual
  task bookkeeping anywhere, verified by a teardown test.
- **The scripted finale is a product decision.** The last ~35 seconds are
  authored, not sampled: the trailing team closes the gap and its star
  wins it at the horn — so a demo always ends on the moment live sports
  is about. A property test proves both across 20 seeds.
- **Motion is policy.** `CourtsideTheme.motion`/`.crossfade` define what
  Reduce Motion means once, and every animation goes through them. The
  buzzer-beater also posts a VoiceOver announcement, and the score digits
  scale with Dynamic Type.

## Tests

20 tests across three suites — reducer rules, script determinism and the
buzzer-beater guarantee (parameterized over 20 seeds), clock monotonicity,
stream delivery, and prompt producer teardown on cancellation.

## Process

Built milestone by milestone on reviewed feature branches
(`feature/m1-engine` → `feature/m5-readme-demo`), with code review by a
second AI agent carrying a SwiftUI skill — the review history is in the
merge commits. Teams and players are fictional.

- [x] M0 — scaffold: package layout, app shell, XcodeGen config
- [x] M1 — engine: models, deterministic script, simulator stream, reducer + tests
- [x] M2 — game card: score header, play-by-play ticker, momentum strip
- [x] M3 — head-to-head: expanding live star comparison, crunch-time auto-expand
- [x] M4 — polish: buzzer-beater moment, haptics, Reduce Motion, VoiceOver
- [x] M5 — README, demo recording, fresh-clone verification
