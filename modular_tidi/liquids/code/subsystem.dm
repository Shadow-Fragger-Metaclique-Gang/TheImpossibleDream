SUBSYSTEM_DEF(liquid)
	name = "Liquids"
	init_order = INIT_ORDER_LIQUID
	priority = FIRE_PRIORITY_LIQUID
	wait = 1
	flags = SS_KEEP_TIMING
	runlevels = RUNLEVELS_DEFAULT
	var/live = FALSE
	var/list/pending_edits = list()
	var/wet_count = 0
	var/list/puddles = list()
	var/list/submersion_dirty = list()
	var/batching_edits = FALSE
	var/list/overlay_appearance_cache = list()
	var/list/result_queue = list()
	var/result_cursor = 0
	var/result_deltas_left = -1
	var/delta_backlog = 0
	var/list/band_queue = list()
	var/band_cursor = 0
	var/bands_left = -1
	var/band_backlog = 0
	var/engine_zn = 0
	var/tick_in_flight = FALSE
	var/list/redraw_queue = list()
	var/list/pending_mats = list()
	var/list/idle_queries = list()
	var/engine_idle = FALSE
	var/woken = TRUE
	var/list/sources = list()
	var/list/sinks = list()
	var/list/watched_depths = new /list(DEPTH_WATCH_SLOTS)
	var/list/watched_kinds = new /list(DEPTH_WATCH_SLOTS)
	var/list/pending_edges = list()

/datum/controller/subsystem/liquid/Initialize()
	if(!impossible_rust_load() || !start_engine())
		pending_edits = list()
	return ..()

/datum/controller/subsystem/liquid/stat_entry(msg)
	if(!live)
		msg += "OFF"
	else
		msg += "wet:[wet_count]|backlog:[delta_backlog]"
	return ..()

/datum/controller/subsystem/liquid/proc/z_links()
	var/list/links = list()
	for(var/z in 1 to world.maxz)
		var/up = 0
		var/down = 0
		if(z <= length(SSmapping.multiz_levels))
			var/turf/corner = locate(1, 1, z)
			var/turf/above = get_step_multiz(corner, UP)
			var/turf/below = get_step_multiz(corner, DOWN)
			up = above ? above.z : 0
			down = below ? below.z : 0
		links += list(z, up, down)
	return links

/datum/controller/subsystem/liquid/proc/load_plane(z)
	var/list/codes = new /list(world.maxx * world.maxy)
	var/i = 0
	for(var/turf/T as anything in block(locate(1, 1, z), locate(world.maxx, world.maxy, z)))
		codes[++i] = T.liquid_terrain()
	return liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_load_plane")(z, codes), "liquid_load_plane [z]")

/datum/controller/subsystem/liquid/proc/sync_z_levels()
	if(world.maxz <= engine_zn)
		return
	if(!liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_grow")(world.maxz, z_links()), "liquid_grow"))
		return
	for(var/z in engine_zn + 1 to world.maxz)
		if(!load_plane(z))
			return
	engine_zn = world.maxz
	woken = TRUE

/datum/controller/subsystem/liquid/proc/start_engine()
	if(!liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_init")(world.maxx, world.maxy, world.maxz, z_links()), "liquid_init"))
		return FALSE
	for(var/z in 1 to world.maxz)
		if(!load_plane(z))
			return FALSE
		CHECK_TICK
	engine_zn = world.maxz
	for(var/path in GLOB.liquid_mat_paths)
		if(!register_mat(path))
			return FALSE
	var/list/config = list(
		"edge_drain" = TRUE,
		"evap_threshold" = 0,
		"ubend" = TRUE,
		"ubend_rate" = LIQUID_UBEND_RATE,
		"band1" = FLUID_BAND_EDGE_1,
		"band2" = FLUID_BAND_EDGE_2,
		"band3" = FLUID_BAND_EDGE_3,
		"band4" = FLUID_BAND_EDGE_4,
		"band5" = FLUID_BAND_EDGE_5,
		"band6" = FLUID_BAND_EDGE_6,
		"vis_hold_ticks" = LIQUID_VIS_HOLD_TICKS,
		"vis_regions" = TRUE,
		"fixed_mats" = length(subtypesof(/datum/liquid)),
		"vis_floor" = SUBMERSION_PRONE_FLUID_THRESHOLD,
		"soft_hold" = LIQUID_WATERLINE_HOLD_TICKS,
		"soft_margin" = LIQUID_WATERLINE_MARGIN,
		"seep_head" = MAX_FLUID_VOLUME,
		"seep_pulse" = LIQUID_SEEP_PULSE,
	)
	for(var/key in config)
		if(!liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_config")(key, config[key]), "liquid_config [key]"))
			return FALSE
	for(var/depth in 1 to MAX_FLUID_VOLUME)
		var/kinds = depth_kinds(depth)
		if(kinds)
			watch_depth(depth, kinds)
	flush_depth_edges()
	live = TRUE
	pending_mats.Cut()
	if(length(pending_edits))
		flush_pending_edits("liquid_edit startup")
	log_world("Liquids: engine live ([length(GLOB.liquid_mat_ids)] liquids, [world.maxx]x[world.maxy]x[world.maxz])")
	return TRUE

/datum/controller/subsystem/liquid/proc/depth_kinds(depth)
	. = 0
	var/below = depth - 1
	if((depth >= MIN_FLUID_VOLUME) != (below >= MIN_FLUID_VOLUME))
		. |= LIQUID_CROSSED_WET
	if((depth >= LIQUID_DOUSE_THRESHOLD) != (below >= LIQUID_DOUSE_THRESHOLD))
		. |= LIQUID_CROSSED_DOUSE
	if(FLUID_LEVEL_FROM_SUM(depth) != FLUID_LEVEL_FROM_SUM(below))
		. |= LIQUID_CROSSED_LEVEL
	if(LIQUID_TIER_FOR(depth) != LIQUID_TIER_FOR(below))
		. |= LIQUID_CROSSED_TIER
	if((depth >= SUBMERSION_FLUID_THRESHOLD) != (below >= SUBMERSION_FLUID_THRESHOLD))
		. |= LIQUID_CROSSED_SWIM
	if(IMMERSION_STATE(depth) != IMMERSION_STATE(below))
		. |= LIQUID_CROSSED_IMMERSION
	if(SUBMERSION_WATERLINE(depth) != SUBMERSION_WATERLINE(below))
		. |= LIQUID_CROSSED_WATERLINE

/datum/controller/subsystem/liquid/proc/watch_depth(edge, kinds = LIQUID_CROSSED_QUERY)
	if(kinds != LIQUID_CROSSED_WATERLINE)
		watched_depths[edge + 1] = TRUE
	if((watched_kinds[edge + 1] & kinds) == kinds)
		return TRUE
	watched_kinds[edge + 1] |= kinds
	if(edge >= MIN_FLUID_VOLUME)
		pending_edges += edge + kinds * 256
	return TRUE

/datum/controller/subsystem/liquid/proc/flush_depth_edges()
	var/list/edges = pending_edges
	pending_edges = list()
	for(var/edge in edges)
		var/result = call_ext(IMPOSSIBLE_RUST, "byond:liquid_config")("report_edge", edge)
		if(liquid_busy(result))
			pending_edges += edge
		else
			liquid_check(result, "liquid_config report_edge")
	woken = TRUE

/datum/controller/subsystem/liquid/proc/register_mat(path)
	var/id = call_ext(IMPOSSIBLE_RUST, "byond:liquid_register_mat")("[path]")
	if(id != GLOB.liquid_mat_ids[path])
		liquid_check(id, "liquid_register_mat")
		log_world("ImpossibleRust: [path] registered as [id], expected [GLOB.liquid_mat_ids[path]]")
		return FALSE
	var/datum/liquid/fluid = GLOB.liquid_types[path]
	if(fluid.color)
		liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_mat_color")(id, hex2num(copytext(fluid.color, 2, 8))), "liquid_mat_color")
	liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_mat_flow")(id, fluid.flow_permille), "liquid_mat_flow")
	liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_mat_douses")(id, fluid.douses), "liquid_mat_douses")
	liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_mat_tint")(id, fluid.map_tint), "liquid_mat_tint")
	return TRUE

/datum/controller/subsystem/liquid/proc/register_pending_mats()
	for(var/path in GLOB.liquid_mat_paths)
		if(!pending_mats[path])
			continue
		if(!register_mat(path))
			return
		pending_mats -= path

/datum/controller/subsystem/liquid/proc/flush_pending_edits(context)
	woken = TRUE
	var/list/edits = pending_edits
	pending_edits = list()
	liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_edit")(edits), context)

/datum/controller/subsystem/liquid/fire(resumed = FALSE)
	if(world.time >= next_wetness)
		dry_ground()
		if(state != SS_RUNNING)
			return
	if(!live)
		return
	if(world.time >= next_draw_check)
		track_viewers()
	if(length(draw_queue) || draw_block)
		draw_queued()
		if(state != SS_RUNNING)
			return
	if(tick_in_flight)
		var/list/res = call_ext(IMPOSSIBLE_RUST, "byond:liquid_tick_collect")()
		if(!islist(res))
			liquid_check(res, "liquid_tick_collect")
			tick_in_flight = FALSE
			live = !liquid_engine_lost(res)
			return
		if(!length(res))
			return
		tick_in_flight = FALSE
		engine_idle = res[length(res)] == 1
		result_queue += list(res)
		delta_backlog += res[1]
		apply_tail(res, 2 + res[1] * LIQUID_DELTA_WIDTH)
	if(length(band_queue))
		drain_bands()
		if(state != SS_RUNNING)
			return
	if(length(result_queue))
		drain_deltas()
		if(state != SS_RUNNING)
			return
	if(length(submersion_dirty))
		flush_submersion()
	if(length(redraw_queue))
		var/list/redraws = redraw_queue
		redraw_queue = list()
		for(var/turf/T as anything in redraws)
			update_cell_image(T)
	sync_z_levels()
	if(length(pending_edges))
		flush_depth_edges()
	if(length(pending_mats))
		register_pending_mats()
	if(length(pending_edits) && !length(pending_mats) && engine_zn >= world.maxz)
		flush_pending_edits("liquid_edit buffered")
	if(length(idle_queries))
		run_idle_queries()
	run_passes()
	if(engine_idle && !woken)
		return
	var/begun = call_ext(IMPOSSIBLE_RUST, "byond:liquid_tick_begin")()
	if(begun == "ok" || begun == "pending")
		tick_in_flight = TRUE
		engine_idle = FALSE
		woken = FALSE
	else
		liquid_check(begun, "liquid_tick_begin")
		live = !liquid_engine_lost(begun)

/datum/controller/subsystem/liquid/proc/query_engine(func, list/arguments, datum/callback/reply)
	if(!live)
		reply.Invoke(null)
		return
	var/result = call_ext(IMPOSSIBLE_RUST, "byond:[func]")(arglist(arguments))
	if(liquid_busy(result))
		idle_queries += list(list(func, arguments, reply))
		return
	if(!liquid_check(result, func))
		result = null
	reply.Invoke(result)

/datum/controller/subsystem/liquid/proc/run_idle_queries()
	var/list/queries = idle_queries
	idle_queries = list()
	for(var/list/query as anything in queries)
		query_engine(query[1], query[2], query[3])

/datum/controller/subsystem/liquid/proc/drain_deltas()
	var/budget = max(LIQUID_APPLY_DELTAS_PER_FIRE, round(delta_backlog / 4) + 1)
	while(length(result_queue))
		var/list/res = result_queue[1]
		if(result_deltas_left < 0)
			result_deltas_left = res[1]
			result_cursor = 2
		while(result_deltas_left > 0)
			if(budget-- <= 0)
				return
			if(!(budget % LIQUID_DELTA_TICK_CHECK) && MC_TICK_CHECK)
				return
			var/turf/T = locate(res[result_cursor], res[result_cursor + 1], res[result_cursor + 2])
			if(T)
				var/sum = res[result_cursor + 3]
				var/kinds = res[result_cursor + 4]
				var/datum/liquid_cell/cell = T.liquid_cell || T.get_liquid_cell()
				var/old_sum = cell.reported_depth
				cell.reported_depth = sum
				cell.synced = TRUE
				if(kinds & LIQUID_CROSSED_WET)
					if(sum >= MIN_FLUID_VOLUME)
						if(old_sum < MIN_FLUID_VOLUME)
							wet_count++
							if(!T.liquid_art)
								add_puddle(T, cell)
					else if(old_sum >= MIN_FLUID_VOLUME)
						wet_count--
						remove_puddle(cell)
				if(kinds & LIQUID_CROSSED_DOUSE)
					if(sum < LIQUID_DOUSE_THRESHOLD)
						cell.doused = FALSE
					else if(!cell.doused)
						cell.doused = TRUE
						T.douse_contents()
				if((kinds & LIQUID_CROSSED_BASIN) && sum > old_sum)
					wake_art_basins(T, cell, sum)
				if(kinds & LIQUID_CROSSED_SWIM)
					nav_mark_dirty(GET_TURF_ABOVE(T))
				if(kinds & (LIQUID_CROSSED_TIER | LIQUID_CROSSED_IMMERSION | LIQUID_CROSSED_WATERLINE))
					if(istype(T, /turf/open/water))
						var/turf/open/water/W = T
						if((kinds & LIQUID_CROSSED_TIER) && W.sync_water_tier())
							refresh_submersion_around(T)
					else if((kinds & (LIQUID_CROSSED_IMMERSION | LIQUID_CROSSED_WATERLINE)) && T.has_submersible())
						refresh_submersion_around(T)
				if((kinds & LIQUID_CROSSED_LEVEL) && (cell.band <= FLUID_EMPTY || !T.liquid_overlay) && (draw_all || LIQUID_DRAWN(T)))
					update_cell_image(T)
			result_cursor += LIQUID_DELTA_WIDTH
			result_deltas_left--
			delta_backlog--
		result_queue.Cut(1, 2)
		result_deltas_left = -1
		result_cursor = 0

/datum/controller/subsystem/liquid/proc/apply_tail(list/res, cur)
	var/n_event = res[cur++]
	for(var/i in 1 to n_event)
		var/turf/source = locate(res[cur], res[cur + 1], res[cur + 2])
		var/turf/target = locate(res[cur + 3], res[cur + 4], res[cur + 5])
		var/amount = res[cur + 6]
		cur += 7
		if(source && target)
			pressure_surge(source, target, amount)
	var/n_fall = res[cur++]
	for(var/i in 1 to n_fall)
		var/turf/landing = locate(res[cur], res[cur + 1], res[cur + 2])
		var/amount = res[cur + 3]
		cur += 4
		landing?.liquid_fall_landed(amount)
	if(res[cur])
		band_queue += list(res, cur)
		band_backlog += res[cur]

/datum/controller/subsystem/liquid/proc/drain_bands()
	var/budget = max(LIQUID_APPLY_BANDS_PER_FIRE, round(band_backlog / 4) + 1)
	while(length(band_queue))
		var/list/res = band_queue[1]
		if(bands_left < 0)
			bands_left = res[band_queue[2]]
			band_cursor = band_queue[2] + 1
		while(bands_left > 0)
			if(budget-- <= 0)
				return
			if(!(budget % LIQUID_DELTA_TICK_CHECK) && MC_TICK_CHECK)
				return
			var/turf/T = locate(res[band_cursor], res[band_cursor + 1], res[band_cursor + 2])
			if(T)
				apply_band(T, res[band_cursor + 3], res[band_cursor + 4], res[band_cursor + 5], res[band_cursor + 6])
			band_cursor += 7
			bands_left--
			band_backlog--
		band_queue.Cut(1, 3)
		bands_left = -1
		band_cursor = 0

/datum/controller/subsystem/liquid/proc/refresh_submersion_around(turf/T)
	submersion_dirty[T] = TRUE
	var/turf/above = GET_TURF_ABOVE(T)
	if(above && isopenspace(above))
		submersion_dirty[above] = TRUE

/datum/controller/subsystem/liquid/proc/flush_submersion()
	var/list/dirty = submersion_dirty
	submersion_dirty = list()
	for(var/turf/T as anything in dirty)
		T.refresh_submersion()

/datum/controller/subsystem/liquid/proc/add_puddle(turf/T, datum/liquid_cell/cell)
	if(cell.puddle_index)
		return
	puddles += T
	cell.puddle_index = length(puddles)

/datum/controller/subsystem/liquid/proc/remove_puddle(datum/liquid_cell/cell)
	var/index = cell.puddle_index
	if(!index)
		return
	var/last_index = length(puddles)
	if(index != last_index)
		var/turf/last = puddles[last_index]
		puddles[index] = last
		last.get_liquid_cell().puddle_index = index
	puddles.len--
	cell.puddle_index = 0

/datum/controller/subsystem/liquid/proc/apply_band(turf/T, band, mat, rgb, vis = -1)
	var/datum/liquid_cell/cell = T.liquid_cell || T.get_liquid_cell()
	if(cell.vis_depth != vis)
		var/old_visual = cell.vis_depth >= 0 ? cell.vis_depth : cell.reported_depth
		cell.vis_depth = vis
		var/new_visual = vis >= 0 ? vis : cell.reported_depth
		if(SUBMERSION_SIGNATURE(old_visual) != SUBMERSION_SIGNATURE(new_visual) && !istype(T, /turf/open/water) && T.has_submersible())
			refresh_submersion_around(T)
	if(cell.band == band && cell.band_mat == mat && cell.band_rgb == rgb)
		return
	var/was_surface = cell.band >= FLUID_FULL
	var/old_rgb = cell.band_rgb
	var/band_changed = cell.band != band
	var/mat_changed = cell.band_mat != mat
	cell.band = band
	cell.band_mat = mat
	cell.band_rgb = rgb
	if(old_rgb != rgb)
		cell.band_color = null
	if(mat_changed)
		track_reactive(T, mat)
	if(draw_all || LIQUID_DRAWN(T))
		update_cell_image(T)
	var/is_surface = band >= FLUID_FULL
	if(was_surface != is_surface || (is_surface && old_rgb != rgb))
		update_surface_above(T)
	if(band_changed || mat_changed)
		update_surface_sink(T)
		update_glow(T)

/datum/controller/subsystem/liquid/proc/update_surface_sink(turf/bed)
	var/turf/above = GET_TURF_ABOVE(bed)
	if(!above || !isopenspace(above))
		return
	var/feeding = bed.liquid_cell?.source_rate && above.liquid_bed_below() && get_vis_fluid_level(bed) >= FLUID_FULL
	if(feeding && !above.liquid_cell?.sink_rate)
		above.make_liquid_sink(LIQUID_SURFACE_SINK_RATE)
	else if(!feeding && above.liquid_cell?.sink_rate == LIQUID_SURFACE_SINK_RATE)
		above.remove_liquid_sink()

/datum/controller/subsystem/liquid/proc/pressure_surge(turf/source, turf/target, amount)
	var/flow_dir = get_dir(source, target)
	if(!flow_dir)
		return
	var/throw_range = clamp(round(amount / 15), 1, 4)
	var/throw_speed = clamp(round(amount / 10), 1, 4)
	for(var/atom/movable/AM in target)
		if(AM.anchored || (!ismob(AM) && !isitem(AM)))
			continue
		var/throw_dir = prob(20) ? turn(flow_dir, pick(45, -45)) : flow_dir
		if(isliving(AM))
			var/mob/living/L = AM
			if(amount >= 20)
				L.Knockdown(30)
				to_chat(L, span_danger("A surge of pressurized liquid blasts into you with tremendous force!"))
			else if(amount >= 15)
				L.Knockdown(10)
				to_chat(L, span_warning("The pressurized liquid strikes you with considerable force!"))
			else
				L.Knockdown(5)
				to_chat(L, span_notice("The flowing liquid pushes against you!"))
		AM.throw_at(get_edge_target_turf(target, throw_dir), throw_range, throw_speed)
