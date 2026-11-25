# Fire

**Tag:** `FIRE`

**Created in:** fluids

**Major changes:**
Fire spread from Verdant Retreat, run by the fire engine in `ImpossibleRust.dll` (`modular_tidi/impossible_rust/src/fire/`). Turfs carry fuel (`burn_power`), spread chance (`spread_chance`) and an outdoor flag; burning tiles burn fuel, spread to fuelled neighbours, slow down in rain outdoors and go out in liquid. Hotspots are the visible fire. Without the library, hotspots behave as before.

## Layout

- `_fire.dme`: local includes.
- `_fire_defines.dm`: fire defines.
- `code/subsystem.dm`: `SSfire`, the engine bridge.
- `code/hooks.dm`: hotspots, burning objects, heat exposure and turf changes feeding the engine.
- `code/fuel.dm`: which floors burn (wood, hay, carpet, grass); other rogue floors carry no fuel.


## Core files changed

- `code/controllers/subsystem/fire_spread.dm`: REMOVE near `file scope`
- `code/modules/atmospherics/environmental/LINDA_fire.dm`: REMOVE near `/obj/effect/hotspot/proc/change_firelevel`
- `code/game/objects/structures/rune_ward_structure.dm`: EDIT near `/obj/structure/rune_ward/fire/rune_effect`
- `code/modules/spells/pantheon/inhumen/matthios.dm`: EDIT near `/datum/action/cooldown/spell/matthios/raze/proc/ignite`
- `code/modules/spells/spell_types/familiar_abilities.dm`: EDIT near `/obj/effect/proc_holder/spell/self/infernal_surge/cast`
- `code/modules/spells/spell_types/wizard/invoked_aoe/meteor_storm.dm`: EDIT near `/obj/effect/temp_visual/target/proc/fall`
