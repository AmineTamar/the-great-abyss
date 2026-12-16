---
name: abyss-art
description: Audit The Great Abyss 2D Godot visuals, camera scale and sprite legibility. Use for courtyard framing, asset direction, occlusion and animation reviews.
disable-model-invocation: true
---
# The Great Abyss • 2D art and camera

Use the user's current task to select one section. Default to read-only when asked to audit. Keep proposals separate from observed settings. Prefer a single concrete visual comparison to broad changes. Avoid unrelated documents, full suites and new dependencies for visual-only work.

## Framing audit
1. Inspect project.godot, the active scene, camera and hero scripts, and relevant imports. Resolve the real asset paths. The current directory may be spelled enviroments. Preserve the existing scene, files and editor work.
2. Record logical viewport, window overrides, stretch mode/aspect, actual render size, active camera zoom after limits, sprite scale including parents, and camera reset behavior. The editor toolbar's scale may differ from Camera2D.zoom. Use an isolated run if available. Leave an existing play session alone.
3. At 16:9 compare reset and full-painting views. Prefer rendered captures at 1280 × 720 and 1920 × 1080 when available. Crop out editor chrome and bars for measurements. If only a screenshot is available, mark camera values inferred. Headless checks alone cannot confirm legibility.
4. Calculate visible hero height using the painted silhouette, excluding transparent padding and detached FX. With uniform 2D scaling, height fraction ≈ painted height × effective sprite scale × camera zoom / logical view height. Compare with the captured fraction. For the original 1254 square sprite, the 10% alpha bounds are about 1163 px tall. Remeasure after asset changes.
5. For this 1672 × 941 world at logical 1280 × 720, full painting zoom ≈ 0.766. At sprite scale 0.068 expect 8.4% there and 11% at zoom 1.0. Test scale 0.089 only at wide framing. Target 10 to 12% as a trial. Keep sprite size stable while zooming. A fixed 16:9 plate can use canvas_items and keep. Confirm settings before suggesting changes. No change to world positions or collision for a display-only issue.
6. If changes are requested, vary one factor at a time. First frame, then character size, then local contrast if needed. Keep movement, collisions, anchor and background unchanged. Report the smallest useful difference and what remains visually unverified.

## Art direction
- Original full 2D painterly anime fantasy. A fixed, elevated 35° camera impression with diagonal masonry. Projection is baked into this painting. Preserve straight screen-relative movement.
- Warm light from upper left, cool blue-green distant terraces, subdued slate paving. Keep a clear route to descending stairs and visible evidence of deeper layers. Cluster detail along the perimeter. Reserve the middle for movement.
- The Lightkeeper has silver hair, a navy ribbon, ivory bell coat with restrained blue embroidery, dark boots and a warm amber lantern. Keep these large shapes readable on shaded slabs, sunlit steps and near the edge. Before changing all colors, isolate where the silhouette disappears. Test a subtle contour or stronger contact shadow separately. Shape the lantern light around its attachment if later approved.
- A single painting cannot hide parts of a character. Separate only the near pillars or railings that actually need occlusion. Preserve registration, sort at the base when appropriate, and check both sides of each obstacle. Keep the hero trackable behind tall cover.
- For future chambers, block out movement, exits and dodge space first. Then paint registered layers. Render a quiet floor, separate foreground and a distant abyss with its own optional motion. Avoid scattering isolated props across the playable area.

## Asset and animation review
- Keep the art master. Use real RGBA transparency, no baked cast shadow, consistent canvas, palette and ground pivot. Check actual files, including PNG dimensions, alpha and edges against light and dark. Prefer lossless imports for the first pass, linear filtering with mipmaps for the heavily reduced hero, and compare the background in motion before changing filters.
- Pilot a single southeast run cycle with separate frames in AnimatedSprite2D and SpriteFrames. Use a fixed ground pivot across frames. Preserve intentional body bob and avoid foot sliding. Inspect first/last transition and an idle-to-run reversal. Side mirroring also switches the lantern hand. Resolve this before final combat animation.
- Keep effects subordinate to the hero silhouette and enemy warnings. Use directional impacts and brief localized highlights. Profile the actual rendered scene before optimization.

## Return
Give actual settings, measured vs estimated hero percentage, one recommendation with its trade-off and a short verification note. Do not treat these suggested values as approved game changes.
