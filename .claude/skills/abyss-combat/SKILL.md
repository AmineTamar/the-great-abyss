---
name: abyss-combat
description: Use for Lightkeeper movement, dash, enemy pursuit, targeting, damage, weapons and crowd behavior in The Great Abyss.
---

Apply only the section relevant to the active task. This reference does not authorize implementation.

## Movement and collision

- Keep movement in screen space. Never multiply gameplay Y by the visual tilt. Simulate on physics ticks and use existing collision geometry. Use velocity in px/s with move_and_slide or displacement in px with move_and_collide. Avoid applying delta twice or moving twice per tick.
- Preserve the existing feet origin and Y sorting. Maintain separate movement, facing and attack aim when needed. Never derive hit geometry from the head, shadow or arrow.
- For timed movement, clamp the final step to the remaining duration. A blocked dash ends without banking remaining distance. Never let a held button repeatedly consume cooldown. Use simulation time so menus can pause it later.

## Enemies and attacks

- Navigate crowds with shared work (one flow field toward the player, a spatial hash for separation), not per-enemy path searches every frame. Check routes on both sides of obstacles, narrow gaps and the cliff. Profile at a measured population before adding pooling.
- Start with nearest valid targets at fire time. Use stable tie-breaking. Reject dead or freed targets. Manual aim must not change movement or reset the shot timer. Decide wall interactions explicitly when implementing attacks.
- Resolve a hit once per intended target and attack instance. Keep immunity independent of visual effects. Guard death and reward emission against duplicate events. Test two enemies contacting the player on the same tick.
- Keep shared definitions immutable and store cooldowns, ranks and temporary effects per instance. Add new abstractions when a second use demonstrates a need. Preserve the five-weapon limit including the primary once loadouts exist.

## Feel

Give danger an observable cue and a viable dodge route. A useful report states what happened, where and under which settings. Prefer one small tuning change with a repeatable comparison.
