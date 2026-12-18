# Project status

_Updated 2026-12-18 by Codex._

**Current package:** none in progress. Waiting for owner playtest feedback on P01.1 and the animated player visual pilot.
**Last completed package:** P01.1, combat identity and boss overhaul (implemented, playtest pending).
**Mode:** RAPID PROTOTYPE.

## Implemented
- M01–M02.6: movement and dash, survival combat with auto-aim and manual aim, crowds (250 enemies),
  F6 performance overlay. Geometric placeholder visuals, 35° camera tilt.
- P01: XP crystals and level-ups (3 cards, 2 rerolls), 5 weapon slots (Magic Bolt, Orbiting Shards,
  Chain Lightning, Ember Burst, Frost Nova, Spirit Blades), 12 passives, enemy variants + elites, wave
  director, Hollow Warden boss, run summary, F7 sandbox.
- P01.1: Q/E/R kit with Radiance combos, behavioural upgrades, three-phase Warden with boss arrival,
  weapon visuals, feedback (shake, hit-stop, slow-mo), procedural sounds, ability HUD.
- Animated player visual pilot in the survival arena. V switches appearance, B cycles sprite height,
  and N/M adjust Run playback speed. Defaults to 64 world px, 12 FPS Idle and 24 FPS Run.

## In progress
Nothing. No half-finished systems known.

## Remaining (next packages, owner to define P02+)
More abilities, status effects and synergies; ability drops, collection and deckbuilding; extraction and
permanent progression; first abyss layer. Modular four-slot ability system is proposed only.

## Known bugs and limitations
- No confirmed open bugs. New tuning is experimental. Preserve the approved baseline in `DESIGN_DECISIONS.md`.

## Pending owner feedback
P01.1 playtest; M02.6 baseline pace playtest; animated player scale and stride readability.

## Recommended next step
Owner playtests the visual pilot and P01.1 (F7 sandbox for abilities/boss), then chooses revisions or defines P02.

## Last verification (2026-12-18)
The survival arena and sprite preview launched headless in Godot 4.8. All 41 existing tests passed.
The supplied asset check verified 16 clips and 336 frames. Arena checks covered movement directions,
stride phase, independent aim, the debug controls, dash effects and the sprite's damage flash.

## Working tree at checkpoint
The local P01.1 checkpoint includes gameplay, tests, documents and project skills. Client settings and Godot caches stay local. Check `git status --short` for subsequent work.
