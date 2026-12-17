# Third-party skills

Source: https://github.com/gamedev-skills/awesome-gamedev-agent-skills (Apache-2.0; LICENSE and NOTICE
are in each folder). All folders are copied unmodified at commit d929391f9a12682101db3dc0e1bb4284d3cc6fc5
(reviewed 2026-12-16; the later commit 70affc7 changes only README images).

| Skill | Installed | Purpose here |
|---|---|---|
| create-game-assets, camera-systems, level-design, godot-animation, godot-shaders | earlier | art (postponed), camera, level layout, tweens, shaders |
| godot-gdscript | 2026-12-16 | typed GDScript, lifecycle and await gotchas, script compile check |
| godot-nodes-scenes | 2026-12-16 | instancing, freed-node safety, scene changes, `.tscn` path checker |
| godot-signals-groups | 2026-12-16 | signal wiring and lifetimes, groups (events such as kills and level-ups) |
| godot-physics | 2026-12-16 | layers and masks, Area2D overlaps, ray and shape queries (2D parts) |
| godot-resources | 2026-12-16 | data-driven weapons, upgrades and enemy stats; duplicate before mutating |
| godot-ui-control | 2026-12-16 | Control layout, containers and gamepad focus for menus such as level-up choices |

Bundled scripts are read-only checks and are run only when a task needs them. `check_godot_project.py`
needs Python, which is not installed here; do not install it for this.

abyss-milestone, abyss-combat and abyss-playtest are project-owned (not upstream).
