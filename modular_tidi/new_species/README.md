# NEW_SPECIES

**Tag:** `NEW_SPECIES`

### Title

Harpies and Dolls

## Description

Finally. At long fuckin' last - Harpies! Dolls! Construct edits, too! I packaged those in, just as a little treat. Dolls have a few things going on for them; they're fragile as fuck, you can pull their limbs off easy, they have crit weakness - so they die instantly at almost any critical strike...

-- and they don't have any of the cool-as-shit mining, labor, wood-burning and coal-eating mechanics that Replicae do...

... but you automatically get Arcane Potential with them, so they have a little surplus of spells that can be used cutely.

Also, harpies. Harpies, harpies, harpies. Surprisingly, they weren't as difficult to set up as dolls were; edits galore to core for 'em, though. Harpies can sing, they can fly, and they're probably insanely weak - especially with Surrealis' combat changes. I wouldn't be against bumping up their armor allowances, honestly.

## Proc Changes:

Overridden in this module (all call the parent unless noted):

- `/mob/living/update_turf_movespeed()`: no turf slowdown while harpy-airborne (returns early, without calling the parent).
- `/obj/structure/table/CanPass()`, `/obj/structure/rack/CanPass()`: harpy-airborne mobs pass.
- `/obj/structure/fluff/railing/flown_over()`: harpy-airborne mobs fly over.
- `/datum/component/riding/human/get_offsets()`: carried passengers hang below a flying harpy.
- `/datum/status_effect/incapacitating/sleeping/tick()`: mends harpy foot hide.
- `/obj/item/natural/stone/attackby()`: sharpens harpy talons.
- `/datum/emote/living/caw`: `sound` two new crow calls.
- `/mob/living/var/flying`, `/mob/living/proc/is_harpy_airborne()`
- `/datum/species/proc/get_pants_clip_mask()`:

Defines:

- `code/__DEFINES/is_helpers.dm`: `isharpy()`, `isdoll()`
- `code/__DEFINES/traits.dm`: `TRAIT_MARIONETTE` the Doll-specific trait, giving them some of the wounding & mechanics of Replicae, aaaaand a macro for both Dolls & Replicae traits: `ARTIFICIAL_BODY()`. Use this if we end up adding any more Artificials with funky traits.
- `code/__DEFINES/mobs.dm`: `DOLL_*` material colors
- `code/__DEFINES/round_statistics.dm`: `STATS_ALIVE_HARPIES`, `STATS_ALIVE_DOLLS`

Master file additions:

- `modular_tidi/global_modules.dm`: `#include "new_species\_new_species.dme"`

Core edits, each marked `NEW_SPECIES`:

- `code/__DEFINES/roguetown.dm`: harpies and dolls added to the race lists. `CLOTHED_RACES_TYPES` is the default clothing `allowed_race` - they've gotta wear clothes, after all.
- `code/modules/mob/living/carbon/human/species.dm`: `banned_traits` species var; `after_post_equipment()` species proc (empty by default).
- `code/_globalvars/special_traits.dm` (`apply_character_post_equipment`): calls `after_post_equipment()` right after the player's virtues.
- `code/modules/virtues/combat.dm`: Arcyne Potential is restricted for dolls, duh.
- `code/modules/jobs/job_types/_job.dm` (`after_spawn`), `code/modules/jobs/job_types/roguetown/adventurer/types/_advclass.dm`: skip `banned_traits`.
- `code/modules/mob/living/grabbing.dm` (`twistlimb`): doll limb popping.
- `code/modules/surgery/organs/tongue.dm`: the four bird calls are added to the wild tongue's `emote_verbs`.
- `code/modules/mob/living/carbon/human/update_icons.dm` (`update_inv_pants`): species pants clip mask.
- `code/game/turfs/open/water.dm` (`Entered`): no soaking while harpy-airborne.
- `code/game/objects/items/rogueitems/instruments.dm`: `not_held` instruments (the harpy song) can play while not in hand, and play from the singer.
- `code/controllers/subsystem/storyteller.dm`, `code/modules/client/round_end_panel.dm`: round statistics.
- About 66 `HAS_TRAIT(x, TRAIT_IRONMAN)` checks in 35 files (wounds, healing, revival, repair, old-god spells, emotes and so on) became `ARTIFICIAL_BODY(x)`. Each changed line ends in `// SURREALIS-EDIT - NEW_SPECIES`; to find them, grep for `ARTIFICIAL_BODY`. `code/modules/roguetown/roguejobs/blacksmith/tools.dm` (`hammerheal`)
- `code/datums/quirk/greater.dm`, `code/datums/quirk/lesser.dm`, `modular_tidi/quirks/code/quirk_list.dm`, `code/modules/virtues/combat.dm`:

## Assets

- `icons/harpy_masc.dmi`, `icons/harpy_femme.dmi`, `icons/harpy_markings.dmi`
- `icons/harpy_misc.dmi`: talons, harpy song organ, song spell icon, flight shadow (states taken from Ratwood's `misc32.dmi`, `surgery.dmi`, `roguespells.dmi`, `effects.dmi`), plus a copy of TIDI's `spell0` spell background.
- `sounds/flight/`: wing flaps and swoops `sounds/bird/`: harpy voice sounds
