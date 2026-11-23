# Liquids

**Tag:** `LIQUIDS`

**Created in:** fluids

**Major changes:**
This module is a grid-based liquid simulation that runs over a bridge to a custom .dll written in rust. The .dll's source code is available under the `modular_tidi/impossible_rust/` module. The cellular automaton runs on a background thread while DM keeps a cache of the total and committed display bands per turf, draws overlays, applies gameplay effects and so on. This is designed such that nothing on the main thread ever has to wait for the sim to finish processing a tick.

## Layout

- `_liquids.dme`: local includes.
- `_liquids_defines.dm`: liquid defines.
- `icons/liquid.dmi`: liquid overlay and trim states not included in `newwater.dmi`
- `code/library.dm`: loads `ImpossibleRust.dll` and checks results
- `code/liquid_types.dm`: `/datum/liquid` type registry
- `code/liquid_cell.dm`: per-turf cache and liquid API (`add_liquid`, `put_liquid`, `take_liquid`, `set_liquid`, `clear_liquids`, `liquid_amounts`, sources, sinks and flow)
- `code/terrain.dm`: handles turfs that block liquid movement and hooks that report changes (mining, doors or windows breaking/opening, dense structures being built, etc.)
- `code/render.dm`: appearance handling
- `code/effects.dm`: an attempt to create an effect that splashes mist around falling liquid
- `code/ground.dm`: douses fires, lets grass/dirt/sand absorb shallow puddles into their wetness, evaporates puddles in the sun or by fires, and rains puddles onto exposed outdoor turfs
- `code/subsystem.dm`: `SSliquid`, the actual subsystem engine.

## Core files changed

- `roguetown.dme`: ADD include of `modular_tidi\liquids\_liquids_defines.dm` after `modular_tidi\verdant_combat\_verdant_combat_defines.dm`.
