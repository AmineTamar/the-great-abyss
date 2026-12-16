# The Great Abyss

Single-player 2D action roguelike: exploration, survival, extraction and character builds.
The player descends through increasingly dangerous layers of a mysterious abyss.
Current goal: one complete playable first layer.

## Creative direction
- Hades-inspired camera and responsive combat.
- Painterly anime fantasy environments; handcrafted illustrated locations.
- Mysterious, atmospheric world with enormous depth.
- The Lightkeeper is the first playable character.
- Approved AI-generated artwork is allowed.

## Approved baseline (do not change without approval)
- Godot 4.8, fully 2D, illustrated isometric environments (perspective is painted in; no extra projection).
- Logical resolution 1280×720, test window 1920×1080, stretch canvas_items / keep / fractional.
- Character scale 0.100, camera zoom 0.766 (character ≈12.4% of viewport height).
- Feet-anchored character, responsive screen-relative WASD, existing collision polygons.
- Smooth texture filtering with mipmaps.
- Courtyard environment, lighting and walkable collision as currently committed.
- Lightkeeper polish: outline/contrast shader, ground shadow, lantern glow and ground light.

## Development sandbox
- `courtyard.tscn` is the official first development sandbox: use it to develop and test animation,
  movement, dash, combat, enemies, weapons, abilities, VFX/SFX, progression, upgrades and balancing.
- Build gameplay systems as reusable, level-independent components; do not couple them to the courtyard.

## Layout
- Main scene: `scenes/environments/courtyard.tscn`; player script: `scripts/lightkeeper.gd`.
- Assets: `assets/` (characters, environments, effects, audio, ui).
- `prototypes/perspective_test/`: archived camera experiment; reference only.
- Skills: `.claude/skills/` (abyss-art is ours; others are pinned third-party, see UPSTREAM.md).
- MCP: Godot MCP bridge (localhost-only, authenticated) via the editor addon in `addons/`.

## Development rules
- Work incrementally; stop after each requested milestone for playtesting.
- Preserve approved decisions.
- Consult only relevant skills.
- Keep gameplay and visual presentation separate.
- Avoid unnecessary complexity and premature optimization.
- Run targeted checks appropriate to each change; avoid repetitive testing and excessive documentation.
- Never send inputs to the user's live game.
- Do not install additional skills or dependencies without approval.
- Never bring back old prototype systems unless requested.
- Keep responses short and token-efficient.
