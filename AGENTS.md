# Repository Guidelines

## Shared workflow

Claude Code and Codex have equal implementation and verification responsibilities.
Start each session with [project status](docs/PROJECT_STATUS.md), then the
[latest handoff](docs/AGENT_HANDOFF.md). Inspect Git status, relevant diffs and
the implementation. Follow [shared development rules](docs/DEVELOPMENT_RULES.md)
for checkpoints, switching agents and completion. Consult [design decisions](docs/DESIGN_DECISIONS.md)
for the approved baseline and experimental work. Read only task-relevant material.

Before gameplay changes, read the relevant sections of [gameplay direction](docs/ABYSS_PLAN.md) and the [roadmap](docs/ABYSS_MILESTONES.md). Start only the requested scope.

## Codex

Use the Commands, Architecture, Conventions and Testing sections of the shared rules for local development. The repository has no configured standalone formatter or linter. Append `-- combat_test` to the test command to filter by filename.

## Commits and Pull Requests

Use short, imperative commit subjects such as `Reset visual direction: geometric test arena and placeholder player`. In pull requests, summarize player-facing changes, link the relevant issue or milestone when available, and include test results and playtest steps. Attach screenshots or clips when they help reviewers assess visual changes.

## Project Skills

Read project skills directly under `.claude/skills/`.

- Read `abyss-milestone/SKILL.md` for a requested package, milestone, or revision. Use the owner's brief and matching roadmap entry to establish scope.
- Read the relevant sections of `abyss-combat/SKILL.md` for movement, collision, aiming, damage, weapons, or enemy behavior.
- Read `abyss-playtest/SKILL.md` for verification and owner playtest preparation. Keep review-only requests read-only.
