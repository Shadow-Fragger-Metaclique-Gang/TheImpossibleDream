# Occlusion

**Tag:** `OCCLUSION`

**Created in:** fluids

**Major changes:**
Fixes held items and other overhangs drawing over neighbouring railings, fences and borders that should be in front of them. BYOND sorts whole atoms, so the part of a mob sprite hanging over a neighbour tile sorts as the mob. Neighbouring occluders expose their live render as a `render_target` while a mob watches them, and the mob masks its overhang with that render, so the occluder's own pixels cover it.

## Layout

- `_occlusion.dme`: local includes.
- `_occlusion_defines.dm`: occluder side flags and filter priority.
- `code/occlusion.dm`: occluder registration, watcher counts on turfs, and mob masks.

## Core files changed
