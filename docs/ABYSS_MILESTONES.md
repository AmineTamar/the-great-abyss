# Development roadmap

Development is package-based: each package combines several related mechanics into one complete playable
loop, implemented in a single task and judged by manual playtests. Start only the package the owner
requests; detailed scope arrives with each request. Default mode: RAPID PROTOTYPE (see docs/DEVELOPMENT_RULES.md).

## Completed foundation

| ID    | Milestone                                            | Status                      |
|-------|------------------------------------------------------|-----------------------------|
| M01   | Movement and dash                                    | Completed                   |
| M02   | First playable survival combat prototype             | Completed                   |
| M02.5 | Movement, aiming and combat feel (Swarm reference)   | Completed                   |
| M02.6 | Combat foundation polish: pace, crowds, performance  | Baseline (playtest pending) |

## Packages

| ID   | Package                                                                  | Status                         |
|------|--------------------------------------------------------------------------|--------------------------------|
| P01  | Combat sandbox: XP, level-ups, weapons, passives, Lantern Recall, enemy variety, elites, wave director, first boss, run summary, F7 sandbox (former M03 + M05, first part of M04) | Implemented |
| P01.1 | Combat identity and boss overhaul: Q/E/R ability kit with Radiance combos, behavioural upgrades, boss arrival and three-phase Warden, weapon visuals, feedback, HUD | Implemented (playtest pending) |
| P02+ | To be defined by the owner from the remaining scope below               |                                |

Remaining planned scope (order and grouping decided per package):
- More active abilities, status effects and synergies (rest of former M04).
- Ability drops, collection and deckbuilding (former M06).
- Extraction and permanent progression, camp, inventory and equipment (former M07).
- First playable abyss layer: map and level design, exploration (former M08); further layers and biomes.
- Story and worldbuilding; final art, animation and audio once the art style is chosen.

## Scope notes

M02: health with hit grace and dash invulnerability, Abyss Crawler pursuer (navigation around obstacles,
contact damage), automatic Magic Bolt with manual aim, escalating spawns (cap 100), combat feedback, HUD,
death and restart.

M02.6: new default pace (player 350, dash 230 px / 0.18 s, crawler 175 ±5%, bolt 0.35 s / 1400 px/s /
600 px), aim indicator readability, crowd separation without stacking, performance for 250 enemies,
readability polish (merged damage numbers, overhead health bar), F6 performance overlay.

P01: XP crystals (merging, magnet pull) and level-ups with three-card choices and two rerolls; five weapon
slots (Magic Bolt, Orbiting Shards, Chain Lightning, Ember Burst, Frost Nova, Spirit Blades; five ranks each);
twelve passives; Lantern Recall (E / RB); Skitter, Brute, Spitter, Charger, Exploder; elites from 1:30;
five-minute wave director; The Hollow Warden boss at 5:00 (two phases); victory/defeat summary; F7 sandbox.
All balance values are experimental.

P01.1: ability kit (passive Radiance marks and bounded chain detonations; Q Lantern Detonation; E Burning
Memory, replacing Lantern Recall; R Dawn Ascension ultimate with an energy meter); zoom reset moved to Home;
level-up pacing (~9 picks before the boss) and behavioural weapon ranks plus ability upgrades; boss arrival
(enemies flee, arena darkens, emergence) and a three-phase Hollow Warden with an enrage desperation attack and
a slow-motion death; weapon/hit/death visuals, damage numbers by type, camera shake, hit-stop, procedural
sounds; HUD ability row and boss phases; procedural card icons; F7 ability and boss tools; per-ability stats.
