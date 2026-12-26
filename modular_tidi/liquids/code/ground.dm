/atom/movable/outdoor_effect
	var/rain_listed = FALSE

/atom/movable/outdoor_effect/Initialize(mapload)
	. = ..()
	source_turf.list_for_rain()

/atom/movable/outdoor_effect/Destroy(force)
	if(force && rain_listed)
		SSliquid.rain_spots -= src
	return ..()

/turf/proc/list_for_rain()
	var/atom/movable/outdoor_effect/spot = outdoor_effect
	if(!spot || spot.rain_listed || !isopenturf(src) || isopenspace(src))
		return
	spot.rain_listed = TRUE
	SSliquid.rain_spots += spot

/turf/open
	var/liquid_absorption = 0

/turf/open/floor/rogue/grass
	liquid_absorption = 1

/turf/open/floor/rogue/dirt
	liquid_absorption = 2

/turf/open/floor/rogue/AzureSand
	liquid_absorption = 3

/obj/proc/water_douse(depth)
	if((resistance_flags & ON_FIRE) || depth >= MAX_FLUID_VOLUME)
		extinguish()

/obj/item/water_douse(depth)
	extinguish()

/obj/machinery/light/rogue
	var/water_douse_depth = MAX_FLUID_VOLUME

/obj/machinery/light/rogue/water_douse(depth)
	if(depth >= water_douse_depth)
		extinguish()

/obj/machinery/light/rogue/campfire
	water_douse_depth = LIQUID_DOUSE_THRESHOLD

/obj/machinery/light/rogue/hearth
	water_douse_depth = LIQUID_DOUSE_THRESHOLD

/turf/proc/dousing_depth()
	var/depth = 0
	var/list/amounts = liquid_amounts()
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if(fluid?.douses)
			depth += amounts[path]
	return depth

/turf/proc/liquid_douse_depth()
	if(!LIQUID_REACHES(src, LIQUID_DOUSE_THRESHOLD) || istype(src, /turf/open/water))
		return 0
	var/depth = dousing_depth()
	return depth >= LIQUID_DOUSE_THRESHOLD ? depth : 0

/atom/movable/proc/is_burning()
	return FALSE

/obj/is_burning()
	return resistance_flags & ON_FIRE

/obj/machinery/light/is_burning()
	return on || (resistance_flags & ON_FIRE)

/mob/living/is_burning()
	return on_fire

/atom/movable/proc/liquid_douse(depth)
	return

/obj/liquid_douse(depth)
	water_douse(depth)

/mob/living/liquid_douse(depth)
	var/turf/T = loc
	if(!isturf(T) || !PLATFORM_OVER_LIQUID(T))
		extinguish_mob()

/obj/machinery/light/update(trigger = TRUE)
	. = ..()
	if(on && isturf(loc))
		var/turf/T = loc
		var/depth = T.liquid_douse_depth()
		if(depth)
			water_douse(depth)

/obj/fire_act(added, maxstacks)
	. = ..()
	if((resistance_flags & ON_FIRE) && isturf(loc))
		var/turf/T = loc
		var/depth = T.liquid_douse_depth()
		if(depth)
			water_douse(depth)

/mob/living/ignite_mob(silent)
	. = ..()
	if(on_fire && isturf(loc))
		var/turf/T = loc
		var/depth = T.liquid_douse_depth()
		if(depth)
			liquid_douse(depth)

/turf/proc/douse_contents()
	if(PLATFORM_OVER_LIQUID(src))
		return FALSE
	var/depth = dousing_depth()
	if(depth < LIQUID_DOUSE_THRESHOLD)
		return FALSE
	for(var/atom/movable/AM in contents)
		if(QDELETED(AM))
			continue
		if(isobj(AM))
			var/obj/O = AM
			O.water_douse(depth)
		else if(isliving(AM))
			var/mob/living/L = AM
			L.liquid_douse(depth)
	return TRUE

/datum/controller/subsystem/liquid
	var/next_behaviors = 0
	var/next_absorption = 0
	var/absorption_cursor = 1
	var/absorption_began = 0
	var/next_evaporation = 0
	var/evaporation_cursor = 1
	var/evaporation_began = 0
	var/list/evaporation_heat
	var/list/rain_spots = list()
	var/rain_owed = 0
	var/last_rain = 0

/datum/controller/subsystem/liquid/proc/run_passes()
	if(world.time >= next_behaviors)
		next_behaviors = world.time + LIQUID_BEHAVIOR_INTERVAL
		soak_mobs()
	if(world.time >= next_reaction && length(reactive_turfs))
		react_liquids()
	if(world.time >= next_kindle && length(lava_beds))
		kindle_shores()
	if(world.time >= next_heat && length(heated))
		heat_mobs()
	if(world.time >= next_current && length(currents))
		push_currents()
	if(world.time >= next_absorption)
		absorb_puddles()
	if(world.time >= next_evaporation)
		evaporate_puddles()
	inject_rain()

/datum/controller/subsystem/liquid/proc/fire_turfs()
	var/list/turfs = list()
	for(var/turf/T as anything in SSfire.active_fire_turfs)
		turfs[T] = TRUE
	for(var/obj/effect/hotspot/H as anything in SShotspots.hotspots)
		if(!H.engine_managed)
			continue
		var/turf/T = get_turf(H)
		if(T)
			turfs[T] = TRUE
	for(var/obj/machinery/light/F in GLOB.fires_list)
		if(F.on)
			var/turf/T = get_turf(F)
			if(T)
				turfs[T] = TRUE
	for(var/obj/O as anything in SSfire_burning.processing)
		var/turf/T = get_turf(O)
		if(T)
			turfs[T] = TRUE
	return turfs

/datum/controller/subsystem/liquid/proc/absorb_puddles()
	var/total = length(puddles)
	if(!total)
		next_absorption = world.time + LIQUID_ABSORPTION_INTERVAL
		return
	if(absorption_cursor > total)
		absorption_cursor = 1
	if(absorption_cursor == 1)
		absorption_began = world.time
	var/last = min(absorption_cursor + LIQUID_SWEEP_SLICE - 1, total)
	for(var/i in absorption_cursor to last)
		var/turf/open/T = puddles[i]
		if(!istype(T) || istype(T, /turf/open/water) || !T.liquid_absorption)
			continue
		if(!LIQUID_REACHES(T, MIN_FLUID_VOLUME) || LIQUID_REACHES(T, LIQUID_ABSORPTION_MAX_DEPTH + 1))
			continue
		var/datum/liquid/fluid = T.band_liquid()
		if(!fluid)
			continue
		var/absorbed = T.take_liquid(fluid.key, T.liquid_absorption)
		if(absorbed > 0)
			T.add_water(absorbed * LIQUID_ABSORPTION_WETNESS_MULT)
	absorption_cursor = last + 1
	next_absorption = last < total ? world.time : max(world.time, absorption_began + LIQUID_ABSORPTION_INTERVAL)

/datum/controller/subsystem/liquid/proc/evaporate_puddles()
	var/total = length(puddles)
	if(evaporation_cursor > total)
		evaporation_cursor = 1
	if(evaporation_cursor == 1)
		evaporation_began = world.time
	var/last = min(evaporation_cursor + LIQUID_SWEEP_SLICE - 1, total)
	var/is_day = GLOB.tod == "day"
	for(var/i in evaporation_cursor to last)
		var/turf/open/T = puddles[i]
		if(!istype(T) || istype(T, /turf/open/water))
			continue
		if(!LIQUID_REACHES(T, MIN_FLUID_VOLUME) || LIQUID_REACHES(T, LIQUID_EVAP_THRESHOLD))
			continue
		if(!is_day || !T.outdoor_effect || T.outdoor_effect.weatherproof)
			evaporation_heat ||= heated_turfs()
			if(!evaporation_heat[T])
				continue
		var/datum/liquid/fluid = T.band_liquid()
		if(fluid)
			T.take_liquid(fluid.key, LIQUID_EVAP_AMOUNT)
	evaporation_cursor = last + 1
	if(last < total)
		return
	evaporation_heat = null
	next_evaporation = max(world.time, evaporation_began + LIQUID_EVAP_INTERVAL)

/datum/controller/subsystem/liquid/proc/heated_turfs()
	var/list/heated = list()
	for(var/turf/B as anything in fire_turfs())
		for(var/turf/N as anything in RANGE_TURFS(1, B))
			heated[N] = TRUE
	return heated

/turf/proc/band_liquid()
	var/mat = liquid_cell?.band_mat
	if(mat >= 1 && mat <= length(GLOB.liquid_mat_paths))
		return GLOB.liquid_types[GLOB.liquid_mat_paths[mat]]
	return dominant_liquid()

/datum/controller/subsystem/liquid/proc/inject_rain()
	var/datum/particle_weather/W = SSParticleWeather.runningWeather
	var/elapsed = min(world.time - last_rain, RAIN_INJECT_INTERVAL)
	last_rain = world.time
	var/list/spots = rain_spots
	if(!W?.running || W.target_trait != PARTICLEWEATHER_RAIN || !length(spots))
		rain_owed = 0
		return
	rain_owed += length(spots) * RAIN_INJECT_DENSITY * W.severityMod() * elapsed / RAIN_INJECT_INTERVAL
	var/hits = round(rain_owed)
	if(hits < 1)
		return
	rain_owed -= hits
	batching_edits = TRUE
	for(var/i in 1 to hits)
		var/atom/movable/outdoor_effect/spot = pick(spots)
		if(!spot.weatherproof)
			rain_hit(spot.source_turf)
	batching_edits = FALSE
	if(length(pending_edits) && !length(pending_mats) && engine_zn >= world.maxz)
		flush_pending_edits("rain")

/datum/controller/subsystem/liquid/proc/rain_hit(turf/open/T)
	if(!istype(T) || isopenspace(T) || T.liquid_art || !T.outdoor_effect || T.outdoor_effect.weatherproof)
		return
	if(T.liquid_absorption)
		T.add_water(RAIN_INJECT_AMOUNT * LIQUID_ABSORPTION_WETNESS_MULT)
		return
	T.add_liquid(WATER, RAIN_INJECT_AMOUNT)
