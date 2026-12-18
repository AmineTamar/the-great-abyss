# Design decisions

Three categories. Only the owner promotes **Experimental** or **Proposed** items to **Approved**;
never do it silently. Direction and open questions: `docs/ABYSS_PLAN.md`.

## Approved (do not change without owner approval)

**Game.** Single-player 2D action survival roguelike on PC (keyboard, mouse, controller). The Lightkeeper
(Lantern Keeper in older notes) is the first playable character. Original content; references: Vampire
Survivors (pressure, growth), Hades (evasive timing, readable danger), Swarm (aim flexibility).

**Priorities.** 1 gameplay mechanics · 2 combat and enemy behaviour · 3 character and weapon progression ·
4 exploration and extraction · 5 map and level design · 6 story and worldbuilding · 7 completing Layer 1.

**Art.** Style undecided (pixel art a strong candidate); art production postponed. Simple geometric
placeholders only. Previous painterly art archived at git tag `archive/painterly-courtyard`.

**Display and camera.**
- Godot 4.8, fully 2D. Fixed 35° elevated orthographic view: ground depth × sin 35°, heights × cos 35°
  (`scripts/camera_tilt.gd`); gameplay and movement stay in plain screen space.
- Logical 1280×720, test window 1920×1080, stretch canvas_items / keep / fractional.
- Camera zoom 0.766; character ≈116 world px tall (≈12.4% of viewport height). Wheel zoom kept;
  Home restores default zoom only. Do not bind Home or R to restart.

**Movement.** Feet-anchored character, 7 px feet collision, responsive screen-relative movement.
Walk 350 world px/s with instant response. Dash 230 px / 0.18 s / 1.8 s cooldown (accepted M02.6).
Movement is independent of aiming.

**Input (InputMap, all devices).** move_* = WASD + left stick (dead zone 0.22); dash = Space + controller
south; aim_toggle = C + right-stick click (AUTO/MANUAL); aim_* = right stick (manual whenever deflected);
ability_q = Q + LB; ability_e = E + RB; ultimate = R + Y (P01.1). Q also rerolls, only in the level-up menu.

**Combat defaults (M02.6).** Magic Bolt every 0.35 s, 1400 px/s, 600 px range; Abyss Crawler 175 px/s ±5%.
Owner playtesting of this baseline remains pending. F4 keeps the faster Test7-equivalent pace for comparison. Automatic attacks with manual aim override,
directional dash, active abilities. At most five simultaneous weapons including the primary.

**Architecture.** Gameplay independent of visuals; reusable level-independent components; shared upgrade
definitions in `upgrades.gd`, run modifiers through `run_stats.gd`; no autoloads/Themes/display or
physics-interpolation changes unless requested.

**Meta structure (concept).** Keep collection (owned), deck (prepared), run build (equipped) and unsecured
loot separate when those features arrive. No persistence or deck framework yet.

## Experimental (awaiting playtest)
- Animated Lightkeeper pilot in the survival arena. The starting size is a 64 world px reference
  silhouette with the supplied feet pivot. Idle plays at 12 FPS and Run at 24 FPS by default.
- All P01 and P01.1 balance values: XP curve and level-up pacing (~9 picks before the boss), weapon and
  passive ranks, enemy stats (Skitter, Brute, Spitter, Charger, Exploder), elites from 1:30, wave
  director timings, Hollow Warden (boss at 5:00, three phases with enrage) values.
- P01.1 ability kit: passive Radiance marks with bounded chain detonations; Q Lantern Detonation;
  E Burning Memory (replaced Lantern Recall); R Dawn Ascension ultimate with an energy meter.

## Proposed (future; do not implement until the owner requests it)
- Modular champion building: four configurable active ability slots; abilities interact through shared
  rules for natural synergy, mechanical transformations and emergent combos.
- Ability drops, collection and deckbuilding; extraction, camp, permanent progression, inventory and
  equipment; first playable abyss layer. See `docs/ABYSS_MILESTONES.md`.
- Open: starting kit, deck size, offer weights, duplicates, permanent stat growth, death penalties,
  protected slots, exact ability designs, final art.

## Rejected or superseded
- Painterly illustrated courtyard with perspective painted into the background (archived; replaced by
  the geometric arena and the 35° camera tilt).
- Character scale 0.100 sprite baseline (superseded by the ≈116 px placeholder height).
- Zoom reset on R (moved to Home in P01.1; R is the ultimate).
- Lantern Recall as the E ability (replaced by Burning Memory in P01.1).
