/obj/effect/hotspot
	var/engine_managed = TRUE

/obj/effect/hotspot/vampiric
	engine_managed = FALSE

GLOBAL_VAR_INIT(magic_fire_spreads, FALSE)
GLOBAL_VAR_INIT(burning_mobs_ignite, FALSE)

/obj/effect/hotspot/magic
	engine_managed = FALSE
	var/spreads

/obj/effect/hotspot/magic/Initialize(mapload, starting_volume, starting_temperature, life)
	engine_managed = isnull(spreads) ? GLOB.magic_fire_spreads : spreads
	return ..()

/obj/effect/hotspot/magic/meteor_storm

/obj/effect/hotspot/magic/matthios

/obj/effect/hotspot/magic/familiar

/obj/effect/hotspot/magic/flame_rune

/world/AVerbsDebug()
	. = ..()
	. += /client/proc/toggle_magic_fire_spread

/client/proc/toggle_magic_fire_spread()
	set category = "Debug"
	set name = "Toggle Magic Fire Spread"
	if(!check_rights(R_DEBUG))
		return
	GLOB.magic_fire_spreads = !GLOB.magic_fire_spreads
	message_admins("[key_name_admin(src)] turned magical fire spread [GLOB.magic_fire_spreads ? "ON" : "OFF"].")
	log_admin("[key_name(src)] turned magical fire spread [GLOB.magic_fire_spreads ? "on" : "off"].")

/obj/effect/hotspot/Initialize(mapload, starting_volume, starting_temperature, life)
	. = ..()
	if(!SSfire.live || !engine_managed || . == INITIALIZE_HINT_QDEL)
		return
	SShotspots.hotspots -= src
	if(SSfire.applying)
		return
	fire_queue(FIRE_OP_IGNITE, loc, firelevel)
	if(SSfire.engine_hotspot(loc) != src)
		return INITIALIZE_HINT_QDEL
	addtimer(CALLBACK(src, PROC_REF(expire_unadopted)), FIRE_ADOPT_TIMEOUT)

/obj/effect/hotspot/proc/expire_unadopted()
	if(!QDELETED(src) && !SSfire.active_fire_turfs[loc])
		qdel(src)

/obj/effect/hotspot/Destroy()
	if(SSfire.live && engine_managed && !SSfire.applying && isturf(loc) && !SSfire.engine_hotspot(loc))
		fire_queue(FIRE_OP_EXTINGUISH, loc)
	return ..()

/obj/fire_act(added, maxstacks)
	var/was_burning = resistance_flags & ON_FIRE
	. = ..()
	if(!was_burning && (resistance_flags & ON_FIRE) && isturf(loc))
		fire_add_fuel(loc, clamp(round(max_integrity / 10), 2, 30))

/turf/hotspot_expose(added, maxstacks, soh = 0)
	. = ..()
	if((!soh || GLOB.burning_mobs_ignite) && SSfire.live && prob(fire_catch_chance()))
		fire_queue(FIRE_OP_IGNITE, src, 1)

/turf/open/hotspot_expose(added, maxstacks, soh)
	. = ..()
	if((!soh || GLOB.burning_mobs_ignite) && SSfire.live && prob(fire_catch_chance()))
		fire_queue(FIRE_OP_IGNITE, src, 1)

/turf/ChangeTurf(path, list/new_baseturfs, flags)
	. = ..()
	var/turf/changed = .
	if(!changed || !SSfire.live)
		return
	fire_queue(FIRE_OP_SET_FUEL, changed, clamp(changed.burn_power, 0, 255))
	fire_queue(FIRE_OP_SET_SPREAD, changed, clamp(changed.spread_chance, 0, FIRE_MAX_SPREAD))
	fire_queue(FIRE_OP_SET_EXPOSED, changed, (changed.outdoor_effect && !changed.outdoor_effect.weatherproof) ? 1 : 0)

/obj/item/open_flame(flame_heat = 700)
	return

/obj/item/flashlight/flare/torch/open_flame(flame_heat = 700)
	if(!SSfire.live || !isturf(loc))
		return
	var/turf/T = loc
	if(prob(T.fire_catch_chance()))
		fire_queue(FIRE_OP_IGNITE, T, 1)

/obj/item/flashlight/flare/torch/lantern/open_flame(flame_heat = 700)
	return
