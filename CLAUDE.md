# The Great Abyss

Single-player 2D action roguelike: exploration, survival, extraction and character builds.
The player descends through increasingly dangerous layers of a mysterious abyss.
The Lightkeeper is the first playable character.

## Shared workflow

Claude Code and Codex have equal implementation and verification responsibilities.
Start each session with [project status](docs/PROJECT_STATUS.md), then the
[latest handoff](docs/AGENT_HANDOFF.md). Inspect Git status, relevant diffs and
the implementation. Follow [shared development rules](docs/DEVELOPMENT_RULES.md)
for checkpoints, switching agents and completion. Consult [design decisions](docs/DESIGN_DECISIONS.md)
for the approved baseline and experimental work. Read only task-relevant material.

Before gameplay changes, read the relevant sections of [gameplay direction](docs/ABYSS_PLAN.md) and the [roadmap](docs/ABYSS_MILESTONES.md). Start only the requested scope.

## Claude Code

- Use /abyss-milestone with an ID for a milestone or revision. Consult abyss-combat for combat mechanics
  and /abyss-playtest for verification. Use only relevant skills, and only the project-local copies in
  `.claude/skills/` (ignore abyss-* copies elsewhere, e.g. setup folders).
