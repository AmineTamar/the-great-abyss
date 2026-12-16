# The Great Abyss

Single-player 2D action roguelike: exploration, survival, extraction and character builds.
The player descends through increasingly dangerous layers of a mysterious abyss.
The Lightkeeper is the first playable character.

## Current priorities (gameplay first)
1. Gameplay mechanics
2. Combat and enemy behaviour
3. Character and weapon progression
4. Exploration and extraction
5. Map and level design
6. Story and worldbuilding
7. Completing Layer 1

Art style is undecided (pixel art is a strong candidate). Art production is postponed:
use simple geometric placeholders only. Do not generate or integrate artwork unless asked.
The previous painterly art is archived at git tag `archive/painterly-courtyard`.

## Approved baseline (do not change without approval)
- Godot 4.8, fully 2D. Fixed 35° elevated orthographic view: ground depth × sin 35°, heights × cos 35°
  (`scripts/camera_tilt.gd`); gameplay and movement stay in plain screen space.
- Logical resolution 1280×720, test window 1920×1080, stretch canvas_items / keep / fractional.
- Camera zoom 0.766; character ≈116 world px tall (≈12.4% of viewport height).
- Feet-anchored character with 7 px feet collision, responsive screen-relative WASD.

## Layout
- Main scene: `scenes/environments/test_arena.tscn` (geometric sandbox for all gameplay development).
- Player: `scenes/characters/lightkeeper.tscn`, gameplay in `scripts/lightkeeper.gd`,
  placeholder visual in `scripts/directional_placeholder.gd`.
- Placeholder level pieces: `scripts/arena_floor.gd`, `scripts/arena_block.gd` (Y-sorted boxes with collision).
- Skills: `.claude/skills/` (pinned third-party, see UPSTREAM.md).
- MCP: Godot MCP bridge (localhost-only, authenticated) via the editor addon in `addons/`.

## Development rules
- Build gameplay systems as reusable, level-independent components.
- Keep gameplay and visual presentation separate.
- Work incrementally; stop after each requested milestone for playtesting.
- Preserve approved decisions.
- Consult only relevant skills.
- Avoid unnecessary complexity and premature optimization.
- Run targeted checks appropriate to each change; avoid repetitive testing and excessive documentation.
- Never send inputs to the user's live game.
- Do not install additional skills or dependencies without approval.
- Never bring back old prototype systems unless requested.
- Keep responses short and token-efficient.
