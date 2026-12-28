/obj/effect/hotspot
	var/engine_managed = TRUE

/obj/effect/hotspot/vampiric
	engine_managed = FALSE

GLOBAL_VAR_INIT(magic_fire_spreads, TRUE)
GLOBAL_VAR_INIT(burning_mobs_ignite, FALSE)

/obj/effect/hotspot/magic
	engine_managed = FALSE
	var/spreads

/obj/effect/hotspot/magic/Initialize(mapload, starting_volume, starting_temperature, life, mob/living/culprit)
	var/turf/spot = loc
	engine_managed = isturf(spot) && spot.light_fire(firelevel, culprit, spreads)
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

/obj/effect/hotspot/Initialize(mapload, starting_volume, starting_temperature, life, mob/living/culprit)
	. = ..()
	if(!SSfire.live || !engine_managed || . == INITIALIZE_HINT_QDEL)
		return
	SShotspots.hotspots -= src
	if(SSfire.applying == loc)
		return
	fire_queue(FIRE_OP_IGNITE, loc, firelevel)
	if(isliving(culprit))
		SSfire.blame_tile(loc, culprit)
	if(SSfire.engine_hotspot(loc) != src)
		return INITIALIZE_HINT_QDEL
	addtimer(CALLBACK(src, PROC_REF(expire_unadopted)), FIRE_ADOPT_TIMEOUT)

/obj/effect/hotspot/proc/expire_unadopted()
	if(!QDELETED(src) && !SSfire.active_fire_turfs[loc] && !SSfire.ember_turfs[loc])
		qdel(src)

/obj/effect/hotspot/Destroy()
	if(SSfire.live && engine_managed && isturf(loc) && SSfire.applying != loc && !SSfire.engine_hotspot(loc))
		fire_queue(FIRE_OP_EXTINGUISH, loc)
	return ..()

/obj/effect/hotspot/perform_exposure()
	if(!SSfire.live || !engine_managed)
		return ..()
	if(SSfire.applying == loc)
		return
	var/turf/open/location = loc
	if(istype(location))
		location.active_hotspot = src
		for(var/mob/living/L in location)
			try_fire_act(L, 1, 20)

/obj/effect/hotspot/Crossed(atom/movable/AM, oldLoc)
	if(!SSfire.live || !engine_managed || !isliving(AM))
		return ..()
	var/mob/living/L = AM
	L.burn_on_tile(firelevel)

/turf/proc/expose_to_flame(lights_objects = FALSE, mob/living/culprit)
	if(ignite_liquid() || prob(fire_catch_chance(lights_objects)))
		fire_queue(FIRE_OP_IGNITE, src, 1)
		SSfire.blame_tile(src, culprit)

/turf/proc/light_fire(level = 1, mob/living/culprit, spreads)
	if(isnull(spreads))
		spreads = GLOB.magic_fire_spreads
	if(!spreads || !SSfire.live || liquid_douse_depth())
		return FALSE
	if(!ignite_liquid() && !has_fire_fuel())
		return FALSE
	fire_queue(FIRE_OP_IGNITE, src, level)
	SSfire.blame_tile(src, culprit)
	return TRUE

/turf/proc/splash_burning_oil(mob/living/culprit)
	if(liquid_douse_depth())
		return
	if(!SSfire.live)
		if(!(locate(/obj/effect/hotspot) in src))
			new /obj/effect/hotspot(src, null, null, null, culprit)
		return
	fire_queue(FIRE_OP_MIN_FUEL, src, FIRE_OIL_SPLASH_FUEL)
	fire_queue(FIRE_OP_IGNITE, src, FIRE_OIL_SPLASH_LEVEL)
	SSfire.blame_tile(src, culprit)

/turf/closed/splash_burning_oil(mob/living/culprit)
	if(!SSfire.live || burn_power <= 0)
		return
	fire_queue(FIRE_OP_IGNITE, src, FIRE_OIL_SPLASH_LEVEL)
	SSfire.blame_tile(src, culprit)

/turf/proc/catch_spark()
	if(SSfire.live && ignite_liquid())
		fire_queue(FIRE_OP_IGNITE, src, 1)

/turf/hotspot_expose(added, maxstacks, soh = 0)
	. = ..()
	if((!soh || GLOB.burning_mobs_ignite) && SSfire.live)
		expose_to_flame()

/turf/open/hotspot_expose(added, maxstacks, soh)
	. = ..()
	if((!soh || GLOB.burning_mobs_ignite) && SSfire.live)
		expose_to_flame()

/turf/ChangeTurf(path, list/new_baseturfs, flags)
	var/old_smoke = smoke_band
	. = ..()
	var/turf/changed = .
	if(!changed || !SSfire.live)
		return
	if(changed.smoke_band != old_smoke)
		changed.set_smoke_band(old_smoke)
	changed.queue_fuel()
	fire_queue(FIRE_OP_SET_EXPOSED, changed, changed.fire_exposed() ? 1 : 0)

/turf/proc/queue_fuel()
	fire_queue(FIRE_OP_SET_FUEL, src, clamp(burn_power, 0, 255))
	fire_queue(FIRE_OP_SET_SPREAD, src, clamp(spread_chance, 0, FIRE_MAX_SPREAD))

/turf/open/floor/rogue/wear_surface(path)
	var/old_fuel = burn_power
	var/old_spread = spread_chance
	. = ..()
	if(burn_power != old_fuel || spread_chance != old_spread)
		queue_fuel()

/turf/update_sky_and_weather_states(alist/sky_memo)
	if(!SSfire.live)
		return ..()
	var/was_exposed = fire_exposed() ? 1 : 0
	. = ..()
	var/is_exposed = fire_exposed() ? 1 : 0
	if(is_exposed != was_exposed)
		fire_queue(FIRE_OP_SET_EXPOSED, src, is_exposed)

/datum/reagent/water/reaction_turf(turf/T, reac_volume)
	. = ..()
	if(isopenturf(T))
		return
	var/obj/effect/hotspot/hotspot = locate() in T
	if(hotspot)
		new /obj/effect/temp_visual/small_smoke(T)
		qdel(hotspot)

/obj/item/open_flame(flame_heat = 700)
	return

/obj/item/flashlight/flare/torch/open_flame(flame_heat = 700)
	if(!SSfire.live || !isturf(loc))
		return
	var/turf/T = loc
	T.expose_to_flame(TRUE, get_mob_by_key(fingerprintslast) || thrownby)

/obj/item/flashlight/flare/torch/lantern/open_flame(flame_heat = 700)
	return
