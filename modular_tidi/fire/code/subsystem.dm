SUBSYSTEM_DEF(fire)
	name = "Fire"
	init_order = INIT_ORDER_FIRE
	priority = FIRE_PRIORITY_HOTSPOTS
	flags = SS_BACKGROUND
	wait = 1 SECONDS
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	var/live = FALSE
	var/applying = FALSE
	var/engine_zn = 0
	var/last_rain = FALSE
	var/burnouts = 0
	var/list/pending_edits = list()
	var/list/active_fire_turfs = list()

/datum/controller/subsystem/fire/Initialize()
	if(impossible_rust_load())
		start_engine()
	return ..()

/datum/controller/subsystem/fire/stat_entry(msg)
	msg += live ? "burning:[length(active_fire_turfs)]|burnt:[burnouts]" : "legacy hotspots"
	return ..()

/datum/controller/subsystem/fire/proc/start_engine()
	if(!liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_init")(world.maxx, world.maxy, world.maxz), "fire_init"))
		return FALSE
	for(var/z in 1 to world.maxz)
		if(!load_plane(z))
			return FALSE
		CHECK_TICK
	engine_zn = world.maxz
	live = TRUE
	log_world("Fire: engine live ([world.maxx]x[world.maxy]x[world.maxz])")
	return TRUE

/datum/controller/subsystem/fire/proc/load_plane(z)
	var/list/props = new /list(world.maxx * world.maxy)
	var/i = 0
	for(var/turf/T as anything in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
		props[++i] = T.fire_props()
	return liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_load_plane")(z, props), "fire_load_plane [z]")

/datum/controller/subsystem/fire/proc/sync_z_levels()
	if(world.maxz <= engine_zn)
		return
	if(!liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_grow")(world.maxz), "fire_grow"))
		return
	for(var/z in engine_zn + 1 to world.maxz)
		if(!load_plane(z))
			return
	engine_zn = world.maxz

/datum/controller/subsystem/fire/fire(resumed = FALSE)
	if(!live)
		return
	sync_z_levels()
	var/datum/particle_weather/W = SSParticleWeather.runningWeather
	var/raining = W?.running && W.target_trait == PARTICLEWEATHER_RAIN
	if(raining != last_rain)
		last_rain = raining
		liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_config")("rain", raining ? 1 : 0), "fire_config rain")
	if(!length(pending_edits) && !length(active_fire_turfs))
		return
	if(length(pending_edits))
		var/list/edits = pending_edits
		pending_edits = list()
		liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_edit")(edits), "fire_edit")
	var/list/res = call_ext(IMPOSSIBLE_RUST, "byond:fire_tick")()
	if(!islist(res))
		liquid_check(res, "fire_tick")
		return
	apply_results(res)
	expose_burning()

/datum/controller/subsystem/fire/proc/apply_results(list/res)
	var/cur = 1
	var/n_delta = res[cur++]
	applying = TRUE
	for(var/i in 1 to n_delta)
		var/turf/T = locate(res[cur], res[cur + 1], res[cur + 2])
		var/level = res[cur + 3]
		cur += 4
		if(T)
			set_level(T, level)
	var/n_burnt = res[cur++]
	for(var/i in 1 to n_burnt)
		var/turf/T = locate(res[cur], res[cur + 1], res[cur + 2])
		cur += 3
		if(T)
			T.burn_tile()
			burnouts++
	applying = FALSE

/datum/controller/subsystem/fire/proc/set_level(turf/T, level)
	var/obj/effect/hotspot/H = engine_hotspot(T)
	if(level > 0)
		active_fire_turfs[T] = level
		if(!H)
			H = new /obj/effect/hotspot(T)
		H.change_firelevel(level)
		return
	active_fire_turfs -= T
	if(H)
		qdel(H)

/datum/controller/subsystem/fire/proc/engine_hotspot(turf/T)
	for(var/obj/effect/hotspot/H in T)
		if(H.engine_managed && !QDELETED(H))
			return H
	return null

/datum/controller/subsystem/fire/proc/expose_burning()
	for(var/turf/T as anything in active_fire_turfs)
		var/level = active_fire_turfs[T]
		for(var/atom/movable/AM as anything in T)
			if(QDELETED(AM) || istype(AM, /obj/effect/hotspot))
				continue
			if(isliving(AM))
				var/mob/living/L = AM
				L.fire_act(1, 20)
			else if(isobj(AM))
				var/obj/O = AM
				O.fire_act(FIRE_OBJECT_TEMPERATURE * level)

/proc/fire_queue(op, turf/T, a = 0)
	if(!SSfire.live || !isturf(T))
		return
	SSfire.pending_edits += list(op, T.x, T.y, T.z, a)

/proc/fire_add_fuel(turf/T, amount)
	fire_queue(FIRE_OP_ADD_FUEL, T, amount)

/turf/proc/fire_props()
	var/exposed = (outdoor_effect && !outdoor_effect.weatherproof) ? 1 : 0
	return clamp(burn_power, 0, 255) + clamp(spread_chance, 0, FIRE_MAX_SPREAD) * 256 + exposed * 65536
