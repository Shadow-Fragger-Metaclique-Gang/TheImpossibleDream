# Fire

**Tag:** `FIRE`

**Created in:** fluids

**Major changes:**
Fire spreading mechanic ported from Verdant Retreat. This is run by an engine in `ImpossibleRust.dll` (`modular_tidi/impossible_rust/src/fire/`). Turfs have `burn_power` based on fuel and an outdoor flag to slow or douse fires during downpours. Burning tiles spread fires to neighbours with fuel.

## Layout

- `_fire.dme`: local includes.
- `_fire_defines.dm`: fire defines.
- `code/subsystem.dm`: `SSfire` engine bridge.
- `code/hooks.dm`: hotspots, burning objects, heat exposure and turf changes.
- `code/fuel.dm`: which floors burn.
- `code/visuals.dm`: flame smoke, brightness and shared lights.

## Core files changed

- `code/controllers/subsystem/fire_spread.dm`: REMOVE near `file scope`
- `code/modules/atmospherics/environmental/LINDA_fire.dm`: REMOVE near `/obj/effect/hotspot/proc/change_firelevel`
- `code/modules/atmospherics/environmental/LINDA_fire.dm`: REMOVE near `/obj/effect/hotspot/process`
- `code/game/objects/structures/rune_ward_structure.dm`: EDIT near `/obj/structure/rune_ward/fire/rune_effect`
- `code/modules/spells/pantheon/inhumen/matthios.dm`: EDIT near `/datum/action/cooldown/spell/matthios/raze/proc/ignite`
- `code/modules/spells/spell_types/familiar_abilities.dm`: EDIT near `/obj/effect/proc_holder/spell/self/infernal_surge/cast`
- `code/modules/spells/spell_types/wizard/invoked_aoe/meteor_storm.dm`: EDIT near `/obj/effect/temp_visual/target/proc/fall`
