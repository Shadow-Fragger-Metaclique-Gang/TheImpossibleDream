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
- `code/water.dm`: mapped water as basins (each water turf holds its liquid at its tier's depth and never spills; breaching the ground under a basin's edge releases it), water tiers from liquid depth for soaking/drowning/swimming, and the ground wetness pass that replaced SSwaterlevel
- `code/submersion.dm`: submersion levels and depth for mobs, waterline masks for mobs and objects in liquid, bobbing in water
- `code/breath.dm`: the breath pool, drowning while fully submerged, the breath meter and hold-breath button on the HUD
- `code/swimming.dm`: swimming on openspace above deep water (no sinking while conscious, stamina cost, AI path cost)
- `code/shock.dm`: shocks spread through connected conductive liquid
- `code/ground.dm`: douses fires, lets grass/dirt/sand absorb shallow puddles into their wetness, evaporates puddles in the sun or by fires, and rains puddles onto exposed outdoor turfs
- `code/hazards.dm`: liquid behaviours: lava and acid burn what they touch, water quenches lava into obsidian, acid eats obsidian, murk attaches leeches (the same roll swamps use), flammable liquids catch fire from nearby flames, and permeating liquids soak into mobs standing in them
- `code/content.dm`: obsidian floor and wall, aquifer springs and damp rock, hazard pools (lava, acid, blood, murk), water beds, and carved rivers/lakes that dig a bed on the level below and leave open water above, with a current that carries swimmers
- `code/spills.dm`: spilled reagents become liquids (each reagent registers its own liquid the first time it spills; strong spirits and lamp oil are flammable)
- `code/subsystem.dm`: `SSliquid`, the actual subsystem engine.
- `code/basins.dm`: lava turfs and hot springs as live basins.
- `code/debug.dm`: admin tools in the Debug tab.

## Core files changed

- `code/controllers/subsystem/rogue/water_level.dm`: REMOVE near `file scope`
- `code/controllers/subsystem/season.dm`: EDIT near `/datum/controller/subsystem/season/proc/swap_path_turf`
- `code/datums/components/footstep.dm`: ADD near `/datum/component/footstep/proc/play_humanstep`
- `code/game/objects/items/cigs_lighters.dm`: EDIT near `/obj/item/clothing/mask/cigarette/proc/soaked`
- `code/game/sound.dm`: ADD near `/mob/proc/playsound_local`
- `code/game/turfs/open/floor/roguefloor.dm`: EDIT near `/turf/open/floor/rogue/dirt/proc/become_muddy`, EDIT near `/turf/open/floor/rogue/dirt/road/update_water`, EDIT near `/turf/open/floor/rogue/dirt/update_water`, REMOVE near `/turf/open/floor/rogue/dirt/Crossed`, REMOVE near `/turf/open/floor/rogue/dirt/road/update_water`, REMOVE near `/turf/open/floor/rogue/snow/Crossed`
- `code/game/turfs/open/water.dm`: ADD near `/turf/open/water/swamp/Entered`, ADD near `/turf/open/water/swamp/deep/Entered`, EDIT near `/turf/open/water/Entered`, EDIT near `/turf/open/water/bath`, EDIT near `/turf/open/water/bloody`, EDIT near `/turf/open/water/cleanshallow/deep`, EDIT near `/turf/open/water/cleanshallow`, EDIT near `/turf/open/water/ocean/abyssal`, EDIT near `/turf/open/water/ocean/deep`, EDIT near `/turf/open/water/ocean`, EDIT near `/turf/open/water/pond`, EDIT near `/turf/open/water/river/flow/deep`, EDIT near `/turf/open/water/river/flow/murk/deep`, EDIT near `/turf/open/water/river/flow/murk`, EDIT near `/turf/open/water/river`, EDIT near `/turf/open/water/sewer`, EDIT near `/turf/open/water/swamp/deep`, EDIT near `/turf/open/water/swamp`, EDIT near `/turf/open/water/update_icon`, EDIT near `/turf/open/water`, REMOVE near `/turf/open/water/Entered`, REMOVE near `/turf/open/water/Exited`, REMOVE near `/turf/open/water/swamp/Entered`, REMOVE near `/turf/open/water/swamp/deep/Entered`
- `code/modules/mob/living/carbon/life.dm`: EDIT near `/mob/living/carbon/human/handle_inwater`
- `code/modules/mob/living/life.dm`: EDIT near `/mob/living/carbon/human/check_drowning`, EDIT near `/mob/living/proc/check_drowning`
- `code/modules/mob/living/living.dm`: EDIT near `/mob/living/verb/succumb`
- `code/modules/reagents/chemistry/reagents/other_reagents.dm`: EDIT near `/turf/open/proc/add_water`, EDIT near `/turf/open`
- `tgui/packages/tgui/interfaces/LiquidDebug.tsx`: ADD near `file scope`
- `code/game/turfs/open/lava.dm`: REMOVE near `/turf/open/lava/Initialize`
- `code/modules/hotspring/hotspring.dm`: REMOVE near `/obj/structure/hotspring/Initialize`
