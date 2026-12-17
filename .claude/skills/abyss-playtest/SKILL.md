---
name: abyss-playtest
description: Verify one Great Abyss mechanic, review regressions and prepare an owner playtest without changing gameplay.
argument-hint: "[milestone ID or mechanic]"
disable-model-invocation: true
---

Target: $ARGUMENTS

Read the relevant milestone and the local diff. In review mode do not edit project files. Never send
inputs to the owner's live game; Godot MCP is read-only unless the task explicitly allows changes.
Verification depth follows the development mode in docs/DEVELOPMENT_RULES.md (PROTOTYPE by default).

1. Godot executable: path in .vscode/settings.json. If unavailable, inspect statically and say what is
   unverified.
2. Tests: `<godot> --headless --path . --fixed-fps 60 --script res://tests/run_tests.gd [-- <file filter>]`;
   the exit code is the number of failed tests and any engine error or warning fails a test. Run the
   affected suites; the full suite when cheap, when shared systems changed or at major milestones.
   Smoke run a changed scene: `<godot> --headless --path . --quit-after 240 [scene]`. If a new class_name
   is not registered, run one `--headless --import` pass. Show only failures and summary lines.
3. Check what matters for the change: movement (input edges, distance, collision, cooldown), damage
   (repeated contact, invulnerability, single death), targeting (empty, tied, invalidated targets),
   UI (pause, focus, input leaking into gameplay), data (XP, upgrades, saves: correct totals, no
   duplication). No deliberate bug injection, no exhaustive minor cases, no benchmarks unless requested.
4. Feel, visuals, balance and fun are the owner's call; headless results never prove them.
5. Return pass / fail / unverified per important case, repro steps for failures, a short playtest route
   and one concrete feel question. Do not implement fixes in a review-only request.
