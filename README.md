# QUIZ QUAKE!

Live trivia rounds for Roblox — Kahoot's exact speed formula and their
post-mortem streak fix, rebuilt as pure property-tested functions.

## Core loop

1. Intermission → question (15s timer) → reveal, on a server loop.
2. Questions rotate from a seeded shuffle-bag: no repeats until the
   whole bank is exhausted; every full pass is a permutation.
3. Four A–D buttons. Option TEXTS cross the wire UNMARKED — the correct
   index only goes out at reveal, so there is nothing to sniff.
4. Correct answers score by speed; wrong answers reset your streak.

## Property-test contracts

- **Speed law (Kahoot)**: `points = ⌊1000 × (1 − ((t/timer)/2))⌉` —
  verified against the reference calculation (2s of 30s ⇒ 967);
  sub-0.5s answers ALWAYS max; decay is strictly monotone and floors
  at exactly 50% even past the buzzer.
- **Streak law**: bonuses are ADDITIVE and capped at 500 total — the
  multiplicative-streak board-breaker Kahoot themselves abandoned can't
  recur. Bonus table monotone non-decreasing; equally accurate rivals
  stay catchable.
- **Rotation law**: full passes are permutations across 40 seeds;
  refills preserve the property; deterministic per seed.
- **Guard law**: distinct rejection reasons — too_early / too_late /
  already_answered / out_of_bounds — with strict integer bounds checks
  (no zero, fractional, or string indices).
- **Shuffle integrity**: per-question option shuffles preserve the
  multiset and track exactly one correct display index across 40 seeds.

## Craft laws applied

- Plausible same-scale distractors (years vs years), no "all of the
  above" crutches.
- Difficulty curve easy→hard within a round; short scannable text.
- Immediate feedback after each answer (party-game framing).

## Layout

```
src/shared/     Config + QuestionBank + pure logic
                (QuizRotation, QuizScore, AnswerGuard)
src/server/     Remotes + QuizService (phase machine, guarded scoring)
src/client/     Network + question card/timer/streak/board HUD
tests/          lune headless specs (16) incl. Kahoot-formula ground truth
```

## Commands

```sh
lune run tests/run_tests.luau      # unit tests
lune run tests/syntax_check.luau   # compile-check all sources
rojo build -o quiz-quake.rbxlx     # validate project mapping
rojo serve                         # live-sync into Studio
```

CI runs tests, syntax checks, and a Rojo build on every push.

## Known gaps (v0.1)

- Question bank is inline (~20 questions); needs DataStore-backed packs
- No picture/quote round variety yet
- No Studio playtest yet (human dependency)
