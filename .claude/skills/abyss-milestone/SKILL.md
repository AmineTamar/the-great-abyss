---
name: abyss-milestone
description: Implement one explicitly requested Great Abyss package, milestone or scoped revision in the existing Godot project.
argument-hint: "[P02, milestone ID or revision]"
disable-model-invocation: true
---

Requested work: $ARGUMENTS

Work in the development mode in docs/DEVELOPMENT_RULES.md (RAPID PROTOTYPE unless the owner requests another). A package
is implemented completely in one task through internal stages; do not stop between its mechanics.

1. Read the owner's brief, the matching entry in docs/ABYSS_MILESTONES.md and only the docs and files the
   task needs. If the ID is missing or ambiguous, ask. A revision only
   changes the requested behaviour.
2. Check git status, then read the affected scripts, scenes and tests. Reuse what already works and
   preserve unrelated work.
3. Implement directly: one complete playable loop, closely related mechanics together, reasonable
   decisions made independently. Typed GDScript, modular systems, gameplay separate from visuals,
   balancing values as Inspector exports. No speculative infrastructure, abstractions, optimisation or
   placeholder polish. Use abyss-combat for combat work and a third-party skill only for a specific API.
4. Verify per docs/DEVELOPMENT_RULES.md: launch the affected scene, check errors and warnings, run the relevant tests
   once, add 0–3 focused tests only for important logic. No benchmarks unless the shared performance
   policy calls for them.
5. Report in under ~200 words: implemented, key decisions, tests, known issues, what to playtest. Stop.
