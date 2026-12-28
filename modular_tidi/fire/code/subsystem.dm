SUBSYSTEM_DEF(fire)
	name = "Fire"
	init_order = INIT_ORDER_FIRE
	priority = FIRE_PRIORITY_HOTSPOTS
	flags = SS_BACKGROUND
	wait = 2
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	var/live = FALSE
	var/turf/applying
	var/engine_zn = 0
	var/last_rain = FALSE
	var/burnouts = 0
	var/sim_ticks = 0
	var/next_tick = 0
	var/in_flight = FALSE
	var/engine_idle = TRUE
	var/list/tick_rows
	var/row_kind = FIRE_ROWS_LEVEL
	var/rows_left = 0
	var/row_cursor = 0
	var/list/pending_edits = list()
	var/list/pending_surveys = list()
	var/list/survey_turfs = list()
	var/list/stale_turfs = list()
	var/list/active_fire_turfs = list()
	var/list/ember_turfs = list()
	var/list/arsonists = list()
	var/list/exposing
	var/list/smoke_looks
	var/list/scorched_turfs = list()
	var/list/fading_turfs
	var/next_fade = 0

/datum/controller/subsystem/fire/Initialize()
	if(impossible_rust_load())
		start_engine()
	return ..()

/datum/controller/subsystem/fire/stat_entry(msg)
	msg += live ? "burning:[length(active_fire_turfs)]|embers:[length(ember_turfs)]|burnt:[burnouts]|ticks:[sim_ticks]" : "legacy hotspots"
	return ..()

/datum/controller/subsystem/fire/proc/start_engine()
	if(!liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_init")(world.maxx, world.maxy, world.maxz, SSliquid.z_links()), "fire_init"))
		return FALSE
	for(var/z in 1 to world.maxz)
		if(!load_plane(z))
			return FALSE
		CHECK_TICK
	engine_zn = world.maxz
	smoke_looks = list(new /atom/movable/fire_smoke, new /atom/movable/fire_smoke/medium, new /atom/movable/fire_smoke/thick)
	live = TRUE
	log_world("Fire: engine live ([world.maxx]x[world.maxy]x[world.maxz])")
	return TRUE

/datum/controller/subsystem/fire/proc/lose_engine()
	live = FALSE
	in_flight = FALSE
	tick_rows = null
	for(var/turf/T as anything in active_fire_turfs + ember_turfs)
		qdel(engine_hotspot(T))
	for(var/turf/T as anything in active_fire_turfs)
		T.radiate(GLOB.fire_radiance, -1)
	active_fire_turfs.Cut()
	ember_turfs.Cut()
	arsonists.Cut()
	exposing = null

/datum/controller/subsystem/fire/proc/load_plane(z)
	var/list/props = new /list(world.maxx * world.maxy)
	var/i = 0
	for(var/turf/T as anything in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
		props[++i] = T.fire_props()
	return liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_load_plane")(z, props), "fire_load_plane [z]")

/datum/controller/subsystem/fire/proc/sync_z_levels()
	if(world.maxz <= engine_zn)
		return
	if(!liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_grow")(world.maxz, SSliquid.z_links()), "fire_grow"))
		return
	for(var/z in engine_zn + 1 to world.maxz)
		if(!load_plane(z))
			return
	engine_zn = world.maxz

/datum/controller/subsystem/fire/fire(resumed = FALSE)
	if(!fade_scorches())
		return
	if(!live)
		return
	if(in_flight && !collect_tick())
		return
	if(tick_rows && !apply_rows())
		return
	if(length(exposing) && !expose_burning())
		return
	if(world.time >= next_tick)
		begin_tick()

/datum/controller/subsystem/fire/proc/fade_scorches()
	if(!length(fading_turfs))
		if(world.time < next_fade)
			return TRUE
		next_fade = world.time + FIRE_SCORCH_FADE_INTERVAL
		fading_turfs = scorched_turfs
		scorched_turfs = list()
	while(length(fading_turfs))
		var/turf/open/floor/T = fading_turfs[length(fading_turfs)]
		fading_turfs.len--
		if(istype(T) && T.scorch_level && T.scorch_fades())
			if(!active_fire_turfs[T] && !ember_turfs[T])
				T.fade_scorch()
			if(T.scorch_level)
				scorched_turfs[T] = TRUE
		if(MC_TICK_CHECK)
			return FALSE
	return TRUE

/datum/controller/subsystem/fire/proc/collect_tick()
	var/list/res = call_ext(IMPOSSIBLE_RUST, "byond:fire_tick_collect")()
	if(!islist(res))
		liquid_check(res, "fire_tick_collect")
		in_flight = FALSE
		if(liquid_engine_lost(res))
			lose_engine()
		return FALSE
	if(!length(res))
		return FALSE
	in_flight = FALSE
	engine_idle = res[length(res)]
	tick_rows = res
	row_kind = FIRE_ROWS_LEVEL
	rows_left = res[1]
	row_cursor = 2
	sim_ticks++
	return TRUE

/datum/controller/subsystem/fire/proc/begin_tick()
	sync_z_levels()
	var/datum/particle_weather/W = SSParticleWeather.runningWeather
	var/raining = W?.running && W.target_trait == PARTICLEWEATHER_RAIN
	if(raining != last_rain)
		last_rain = raining
		liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_config")("rain", raining ? 1 : 0), "fire_config rain")
	if(!flush_edits() && engine_idle)
		return
	next_tick = max(next_tick, world.time - wait) + FIRE_TICK_INTERVAL
	var/begun = call_ext(IMPOSSIBLE_RUST, "byond:fire_tick_begin")()
	if(liquid_check(begun, "fire_tick_begin"))
		in_flight = TRUE
	else if(liquid_engine_lost(begun))
		lose_engine()

/datum/controller/subsystem/fire/proc/flush_edits()
	. = FALSE
	for(var/turf/T as anything in survey_turfs)
		T.fire_survey(pending_surveys)
	if(length(pending_surveys))
		liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_survey")(pending_surveys), "fire_survey")
		pending_surveys = list()
		. = TRUE
	if(length(pending_edits))
		liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:fire_edit")(pending_edits), "fire_edit")
		pending_edits = list()
		. = TRUE
	if(length(survey_turfs))
		survey_turfs = list()
	if(length(stale_turfs))
		stale_turfs = list()

/datum/controller/subsystem/fire/proc/apply_rows()
	var/list/res = tick_rows
	while(TRUE)
		while(rows_left > 0)
			rows_left--
			var/at = row_cursor
			var/turf/T = locate(res[at], res[at + 1], res[at + 2])
			switch(row_kind)
				if(FIRE_ROWS_LEVEL)
					row_cursor += 4
					if(!res[at + 3] || !stale_turfs[T])
						set_level(T, res[at + 3])
				if(FIRE_ROWS_BURNT)
					row_cursor += 3
					if(stale_turfs[T] != FIRE_OP_SET_FUEL)
						T.burn_tile()
						burnouts++
				if(FIRE_ROWS_SMOKE)
					row_cursor += 4
					T.set_smoke_band(res[at + 3])
				if(FIRE_ROWS_SURVEY)
					row_cursor += 7
					T.burn_contents(res[at + 3], res[at + 4], res[at + 5], res[at + 6])
					T.fire_survey(pending_surveys)
			if(MC_TICK_CHECK)
				return FALSE
		if(++row_kind > FIRE_ROWS_SURVEY)
			break
		rows_left = res[row_cursor++]
	tick_rows = null
	exposing = active_fire_turfs + ember_turfs
	return TRUE

/datum/controller/subsystem/fire/proc/blame_tile(turf/T, mob/living/culprit)
	if(active_fire_turfs[T] || ember_turfs[T])
		return
	if(isliving(culprit))
		arsonists[T] = culprit.get_harm_owner().get_harm_source()
	else
		arsonists -= T

/datum/controller/subsystem/fire/proc/inherit_blame(turf/T)
	return blame_from(T, T) || blame_from(T, GET_TURF_BELOW(T)) || blame_from(T, GET_TURF_ABOVE(T))

/datum/controller/subsystem/fire/proc/blame_from(turf/T, turf/level)
	if(!level)
		return FALSE
	for(var/turf/near as anything in RANGE_TURFS(1, level))
		if(arsonists[near] && active_fire_turfs[near])
			arsonists[T] = arsonists[near]
			return TRUE
	return FALSE

/datum/controller/subsystem/fire/proc/set_level(turf/T, level)
	if(!level)
		arsonists -= T
	else if(length(arsonists) && !arsonists[T] && !active_fire_turfs[T] && !ember_turfs[T])
		inherit_blame(T)
	if((level > 0) != !!active_fire_turfs[T])
		T.radiate(GLOB.fire_radiance, level > 0 ? 1 : -1)
	if(level > 0)
		active_fire_turfs[T] = level
	else if(active_fire_turfs[T])
		active_fire_turfs -= T
	if(level < 0)
		ember_turfs[T] = TRUE
	else if(ember_turfs[T])
		ember_turfs -= T
	applying = T
	var/obj/effect/hotspot/H = engine_hotspot(T)
	if(level)
		H ||= new /obj/effect/hotspot(T)
		H.change_firelevel(level)
		var/turf/open/floor = T
		if(istype(floor))
			if(level > 0)
				floor.active_hotspot = H
			else if(floor.active_hotspot == H)
				floor.active_hotspot = null
	else if(H)
		qdel(H)
	applying = null
	if(level < 0)
		T.die_to_embers()

/datum/controller/subsystem/fire/proc/engine_hotspot(turf/T)
	for(var/obj/effect/hotspot/H in T)
		if(H.engine_managed && !QDELETED(H))
			return H
	return null

/datum/controller/subsystem/fire/proc/expose_burning()
	var/list/turfs = exposing
	while(length(turfs))
		var/turf/T = turfs[length(turfs)]
		turfs.len--
		for(var/mob/living/L in T)
			var/level = active_fire_turfs[T] || (ember_turfs[T] && FIRE_EMBERS)
			if(level)
				L.burn_on_tile(level)
		if(MC_TICK_CHECK)
			return FALSE
	return TRUE

/proc/fire_queue(op, turf/T, a = 0)
	if(!SSfire.live || !isturf(T))
		return
	SSfire.pending_edits += list(op, T.x, T.y, T.z, a)
	switch(op)
		if(FIRE_OP_IGNITE)
			SSfire.survey_turfs[T] = TRUE
		if(FIRE_OP_EXTINGUISH, FIRE_OP_SET_FUEL)
			SSfire.stale_turfs[T] = max(SSfire.stale_turfs[T], op)

/turf/proc/fire_exposed()
	return outdoor_effect && !outdoor_effect.weatherproof

/turf/proc/fire_props()
	var/flags = (liquid_terrain() & (LIQUID_TERRAIN_BLOCKS|LIQUID_TERRAIN_OPENSPACE)) | (fire_exposed() ? 1 : 0)
	return clamp(burn_power, 0, 255) + clamp(spread_chance, 0, FIRE_MAX_SPREAD) * 256 + flags * 65536
