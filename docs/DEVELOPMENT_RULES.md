# Development rules (shared by Claude Code and Codex)

The repository is the shared source of truth. Approved values live in `docs/DESIGN_DECISIONS.md`;
current state in `docs/PROJECT_STATUS.md`; the latest handoff in `docs/AGENT_HANDOFF.md`; direction and
roadmap in `docs/ABYSS_PLAN.md` and `docs/ABYSS_MILESTONES.md`. Agent-specific notes stay in `CLAUDE.md`
(Claude Code) and `AGENTS.md` (Codex).

## Roles
The owner playtests and makes final decisions. ChatGPT handles game design, technical direction, planning,
implementation briefs and reviews. Claude Code and Codex share implementation equally: implement the
requested package, debug, verify locally and give technical feedback. Only one agent modifies the project
at a time; the owner switches agents, often at usage limits.

## Agent switching protocol
**Session start**
1. Read your agent file, then `PROJECT_STATUS.md` and `AGENT_HANDOFF.md`.
2. Check `git status` and the relevant diffs. Uncommitted work may belong to the owner or the other agent.
3. Read only the docs and code the task needs. Inspect the actual implementation before assuming;
   reconcile outdated docs with the code and the owner's latest instructions.
4. Don't rely only on conversation memory; the other agent may have changed things since.

**During a substantial package**
- Record the current task in `AGENT_HANDOFF.md` before starting (Status: in progress).
- Work in playable stages; after each meaningful stage update the handoff in a few lines
  (done / remaining / files). Leave the project runnable whenever reasonably possible.

**Recovering from an interrupted session**
- Read the handoff checkpoint, inspect the working tree, identify what is actually implemented and what is
  half-done, and continue from the existing code. Never assume an interrupted task is complete; never
  restart it from scratch.

**Session end (proportional to the work)**
- Update `PROJECT_STATUS.md` and replace `AGENT_HANDOFF.md` with the latest handoff (keep its template).
- Update `ABYSS_MILESTONES.md` if a status changed; record new decisions in `DESIGN_DECISIONS.md`.
- Small changes need only a short status/handoff note.

## Collaboration
- Respect existing work, architecture and naming; reuse existing systems; no competing implementations.
- Don't undo or refactor the other agent's working code for style. Fix genuine problems within the
  authorised scope and note them in the handoff.
- If unexpected concurrent changes appear, preserve them and investigate before editing overlapping files.
- Restore superseded prototype systems only on explicit request. Never implement features from later packages without a specific request. The roadmap alone never starts
  a task.

## Git
- Never stage, commit, push, branch, rewrite history, change visibility, or discard/reset/revert changes
  unless the owner asks. The owner controls commits and pushes.
- Commit subjects: short and imperative. Don't commit secrets or `.godot/`.

## Godot and MCP
- Godot 4.8, fully 2D, gl_compatibility renderer. Executable path: `.vscode/settings.json`
  (`godotTools.editorPath.godot4`).
- Both agents use the same local stdio bridge (`godot-mcp-bridge`),
  bound to 127.0.0.1 and authenticated by a per-user token file outside the repository. Client configs are
  separate: `.mcp.json` (Claude Code, git-ignored) and `.codex/config.toml` (Codex). Don't edit the other
  agent's config; never put tokens in files, docs or output.
- Read-only inspection is allowed by default; editor mutations only within requested work.
  Check for unsaved editor scenes before modifying a scene on disk. Never send inputs to or interfere with
  the owner's live game or playtest; run checks headless or off-screen.

## Commands (repository root; `godot` = the 4.8 executable)
- `godot --editor --path .` editor · `godot --path .` survival arena
- `godot --headless --path . --import` refresh imports after a fresh checkout
- `godot --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd [-- <file filter>]` tests

## Architecture
- Main scene `scenes/environments/survival_arena.tscn` (open kiting arena, F1–F4 debug presets);
  `scenes/environments/test_arena.tscn` obstacle sandbox with the movement lab. F6 performance overlay and
  F7 sandbox menu in every combat scene.
- Player: `scenes/characters/lightkeeper.tscn`; gameplay in `scripts/lightkeeper.gd`, `scripts/dash.gd`;
  placeholder visual `scripts/directional_placeholder.gd`; 35° view in `scripts/camera_tilt.gd`.
- Combat: `scripts/combat/` (health, enemy + variants, boss, flow field, spawner, wave director, weapons,
  projectiles, XP field, abilities: Radiance, Lantern Detonation, Burning Memory, Dawn Ascension, session);
  `scenes/combat/combat_session.tscn` (waves, pickups, level-ups, HUD, debug menu, summary);
  `scenes/enemies/`, `scenes/weapons/`.
- Progression: shared definitions `scripts/combat/upgrades.gd`; run state `progression.gd`; run-wide
  modifiers `run_stats.gd` (base exports stay unmodified).
- Visual-only: `scripts/visuals/` (Feedback: shake, hit-stop, slow motion; BurstFx). UI: `scripts/ui/`
  (procedural icons `upgrade_icon.gd`). Procedural sound: `scripts/audio/sfx.gd`.
- Placeholder level pieces: `scripts/arena_floor.gd`, `scripts/arena_block.gd` (Y-sorted boxes).
- Physics layers: 1 world, 2 player, 3 enemies. Assets in `assets/`, tests in `tests/`.

## Conventions
- Typed GDScript, tabs. `snake_case` files/methods/variables/signals, `PascalCase` class names,
  `UPPER_SNAKE_CASE` constants. Balance values as Inspector `@export`s. Controls via InputMap actions.
- Gameplay stays independent of presentation; visual nodes are optional for logic.
- Reusable, modular, level-independent gameplay components.
- No autoloads, Themes, or display/physics-interpolation changes unless requested. 2D only.
- Placeholder geometry only; no artwork unless the owner asks.

## Skills
Project-local copies in `.claude/skills/` only (ignore abyss-* copies elsewhere). Priority: owner >
these docs and project architecture > abyss-* skills > third-party godot-*/discipline skills (technical
references; load only the one needed). `abyss-milestone` for a package/milestone/revision, `abyss-combat`
for combat mechanics, `abyss-playtest` for verification. Preserve upstream files, notices and licences
(`.claude/skills/UPSTREAM.md`). No new skills or dependencies without approval.

## Development mode: RAPID PROTOTYPE (default)
Priorities: fun gameplay, responsive controls, satisfying combat, build variety, complete playable loops,
stability, maintainable code, optimisation when needed, visual polish later. All new balance values are
experimental. Work in substantial packages: implement the whole package through internal stages without
stopping between mechanics, then stop for owner playtest. Make routine technical decisions independently;
ask only when genuinely blocked; flag likely problems or a clearly better approach in the report.
- STANDARD: broader regression tests, fuller verification, relevant performance checks.
- RELEASE: comprehensive tests, profiling, save compatibility, data integrity, export and stability checks.
Critical data integrity or a serious regression justifies extra verification in any mode.

## Testing
- Never delete or weaken existing tests; never inject bugs to validate tests.
- After implementing: launch the affected scene, check errors/warnings, run the relevant suites once
  (concise output), confirm the main feature works. Full suite when cheap, when shared systems change, or
  at major milestones.
- New tests only for important logic (usually 0–3 per package): damage/death, XP, upgrade stacking,
  inventory, save/load, progression, extraction rewards. Not for cosmetics, balance numbers, HUD labels,
  placeholders or exhaustive inputs. Suites: `tests/*_test.gd` extending `tests/test_case.gd`, `test_*`.
- Headless runs use `--fixed-fps 60`: time effects in frame time, not wall-clock.
- The owner judges feel, visuals, difficulty, balance and fun; deliver a playable build and a short list of
  what to try.

## Performance
M02.6 is the baseline. Benchmarks, sweeps, stress tests and optimisation only when requested, for a
measured problem, a new real scaling risk, or a release milestone. Use F6 for manual checks. No pooling,
threading or complex caching without evidence.

## Efficiency and reports
Read only what the task needs; don't re-read unchanged files or print large logs. No extra docs or
temporary benchmark scripts without need. Reports under ~200 words for routine work: what was implemented,
decisions, tests, known issues/unverified behaviour, what to playtest.
