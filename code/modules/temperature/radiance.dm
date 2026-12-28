GLOBAL_LIST_INIT(lava_radiance, list(0, HEAT_TO_RADIANCE(LAVA_SHORE_HEAT), HEAT_TO_RADIANCE(25), HEAT_TO_RADIANCE(11)))
GLOBAL_LIST_INIT(fire_radiance, list(0, HEAT_TO_RADIANCE(45), HEAT_TO_RADIANCE(24)))
GLOBAL_LIST_INIT(hearth_radiance, list(HEAT_TO_RADIANCE(32), HEAT_TO_RADIANCE(30), HEAT_TO_RADIANCE(22), HEAT_TO_RADIANCE(15), HEAT_TO_RADIANCE(8)))
GLOBAL_LIST_INIT(campfire_radiance, list(HEAT_TO_RADIANCE(24), HEAT_TO_RADIANCE(22), HEAT_TO_RADIANCE(14), HEAT_TO_RADIANCE(7)))

/turf/proc/get_radiant_heat()
	. = radiance ? RADIANCE_TO_HEAT(radiance) : 0
	if(SSfire.active_fire_turfs[src])
		. = max(., BURNING_TILE_HEAT)

/turf/proc/blocks_radiance()
	return density && opacity

/obj/machinery/light/rogue
	var/warms = FALSE
	var/list/warmed_turfs

/obj/machinery/light/rogue/hearth
	warms = TRUE

/obj/machinery/light/rogue/forge
	warms = TRUE

/obj/machinery/light/rogue/smelter
	warms = TRUE

/obj/machinery/light/rogue/oven
	warms = TRUE

/obj/machinery/light/rogue/campfire
	warms = TRUE

/obj/machinery/light/rogue/firebowl
	warms = TRUE

/obj/machinery/light/rogue/proc/get_falloff()
	return GLOB.hearth_radiance

/obj/machinery/light/rogue/campfire/get_falloff()
	return GLOB.campfire_radiance

/obj/machinery/light/rogue/campfire/fireplace/get_falloff()
	return GLOB.hearth_radiance

/obj/machinery/light/rogue/firebowl/get_falloff()
	return GLOB.campfire_radiance

/obj/machinery/light/rogue/proc/update_warmth()
	if(!warms)
		return
	for(var/turf/near as anything in warmed_turfs)
		near.shift_radiance(-warmed_turfs[near])
	warmed_turfs = null
	if(!on || QDELETED(src) || !isturf(loc))
		return
	var/list/falloff = get_falloff()
	warmed_turfs = list()
	for(var/turf/near as anything in RANGE_TURFS(length(falloff) - 1, loc))
		if(!reaches_with_heat(near))
			continue
		var/units = falloff[max(get_dist(loc, near), 0) + 1]
		warmed_turfs[near] = units
		near.shift_radiance(units)

/obj/machinery/light/rogue/proc/reaches_with_heat(turf/target)
	var/turf/step = loc
	while(step != target)
		step = get_step_towards(step, target)
		if(!step)
			return FALSE
		if(step != target && step.blocks_radiance())
			return FALSE
	return TRUE
