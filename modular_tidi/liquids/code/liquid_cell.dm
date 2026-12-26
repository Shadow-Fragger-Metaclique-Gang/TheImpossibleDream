/datum/liquid_cell
	var/reported_depth = 0
	var/band = -1
	var/band_mat = 0
	var/band_color
	var/band_rgb = 0
	var/flow_dir = 0
	var/source_type
	var/source_rate = 0
	var/sink_rate = 0
	var/doused = FALSE
	var/basin_level = 0
	var/basin_type
	var/synced = FALSE
	var/vis_depth = -1
	var/puddle_index = 0
	var/seep_ticks = 0

/turf
	var/datum/liquid_cell/liquid_cell
	var/obj/effect/liquid/liquid_overlay

/turf/proc/get_liquid_cell() as /datum/liquid_cell
	if(!liquid_cell)
		liquid_cell = new
	return liquid_cell

/proc/liquid_edit(op, turf/T, a = 0, b = 0)
	if(!T)
		return
	if(!SSliquid.live)
		if(!SSliquid.initialized)
			SSliquid.pending_edits += list(op, T.x, T.y, T.z, a, b)
		return
	SSliquid.woken = TRUE
	if(SSliquid.batching_edits || T.z > SSliquid.engine_zn || length(SSliquid.pending_mats))
		SSliquid.pending_edits += list(op, T.x, T.y, T.z, a, b)
		return
	liquid_check(call_ext(IMPOSSIBLE_RUST, "byond:liquid_edit")(list(op, T.x, T.y, T.z, a, b)), "liquid_edit")

/proc/liquid_change(op, turf/T, liquid_type, amount)
	if(!T || !SSliquid.live)
		return 0
	var/mat = GLOB.liquid_mat_ids[liquid_type]
	if(!mat || T.z > SSliquid.engine_zn || SSliquid.pending_mats[liquid_type])
		return 0
	SSliquid.woken = TRUE
	var/changed = call_ext(IMPOSSIBLE_RUST, "byond:liquid_change")(op, T.x, T.y, T.z, mat, round(amount))
	if(!liquid_check(changed, "liquid_change"))
		return 0
	return changed

/turf/proc/add_liquid(liquid_type, amount)
	var/mat = GLOB.liquid_mat_ids[liquid_type]
	amount = clamp(round(amount), 0, MAX_FLUID_VOLUME - LIQUID_DEPTH(src))
	if(!mat || amount <= 0)
		return 0
	liquid_edit(LIQUID_OP_ADD, src, mat, amount)
	SSliquid.track_liquid(src, liquid_type)
	return amount

/turf/proc/put_liquid(liquid_type, amount)
	. = liquid_change(LIQUID_OP_PUT, src, liquid_type, amount)
	if(.)
		SSliquid.track_liquid(src, liquid_type)

/turf/proc/take_liquid(liquid_type, amount)
	return liquid_change(LIQUID_OP_TAKE, src, liquid_type, amount)

/turf/proc/set_liquid(liquid_type, amount)
	var/mat = GLOB.liquid_mat_ids[liquid_type]
	if(mat)
		liquid_edit(LIQUID_OP_SET, src, mat, max(round(amount), 0))
		SSliquid.track_liquid(src, liquid_type)

/turf/proc/clear_liquids()
	liquid_edit(LIQUID_OP_CLEAR, src)

/turf/proc/liquid_amounts()
	var/list/amounts = list()
	if(!SSliquid.live)
		return amounts
	var/list/pairs = call_ext(IMPOSSIBLE_RUST, "byond:liquid_get")(x, y, z)
	if(!islist(pairs))
		liquid_check(pairs, "liquid_get")
		return amounts
	for(var/i = 1, i < length(pairs), i += 2)
		var/path = GLOB.liquid_mat_paths[pairs[i]]
		if(path)
			amounts[path] = pairs[i + 1]
	return amounts

/turf/proc/liquid_amount(liquid_type)
	var/list/amounts = liquid_amounts()
	return amounts[liquid_type] || 0

/turf/proc/dominant_liquid()
	var/list/amounts = liquid_amounts()
	var/best
	var/best_amount = 0
	for(var/path in amounts)
		if(amounts[path] > best_amount)
			best_amount = amounts[path]
			best = path
	return best ? GLOB.liquid_types[best] : null

/turf/proc/make_liquid_source(rate = 1, liquid_type = WATER)
	var/mat = GLOB.liquid_mat_ids[liquid_type]
	if(!mat)
		return
	var/datum/liquid_cell/cell = get_liquid_cell()
	cell.source_type = liquid_type
	cell.source_rate = rate
	SSliquid.sources[src] = TRUE
	liquid_edit(LIQUID_OP_SET_SOURCE, src, mat, rate)

/turf/proc/remove_liquid_source()
	if(!liquid_cell?.source_rate)
		return
	liquid_cell.source_type = null
	liquid_cell.source_rate = 0
	SSliquid.sources -= src
	liquid_edit(LIQUID_OP_CLEAR_SOURCE, src)

/turf/proc/make_liquid_sink(rate = 1)
	get_liquid_cell().sink_rate = rate
	SSliquid.sinks[src] = TRUE
	liquid_edit(LIQUID_OP_SET_SINK, src, 0, rate)

/turf/proc/remove_liquid_sink()
	if(!liquid_cell?.sink_rate)
		return
	liquid_cell.sink_rate = 0
	SSliquid.sinks -= src
	liquid_edit(LIQUID_OP_CLEAR_SINK, src)

/turf/proc/set_liquid_flow(new_dir)
	if(!new_dir && !liquid_cell?.flow_dir)
		return
	get_liquid_cell().flow_dir = new_dir
	liquid_edit(LIQUID_OP_SET_FLOW_DIR, src, new_dir)

/turf/proc/set_liquid_basin(liquid_type, level)
	var/mat = GLOB.liquid_mat_ids[liquid_type]
	if(!mat)
		return
	var/datum/liquid_cell/cell = get_liquid_cell()
	cell.basin_level = level
	cell.basin_type = liquid_type
	SSliquid.watch_depth(level, LIQUID_CROSSED_BASIN)
	SSliquid.watch_depth(level + 1, LIQUID_CROSSED_BASIN)
	liquid_edit(LIQUID_OP_SET_BASIN, src, mat, level)
	SSliquid.track_liquid(src, liquid_type)
	refresh_liquid_surface()

/turf/proc/clear_liquid_basin()
	if(!liquid_cell?.basin_level)
		return
	liquid_cell.basin_level = 0
	liquid_cell.basin_type = null
	liquid_edit(LIQUID_OP_SET_BASIN, src, 0, 0)
	refresh_liquid_surface()

/turf/proc/refresh_liquid_surface()
	if(!SSliquid.live)
		return
	var/turf/above = GET_TURF_ABOVE(src)
	if(!isopenspace(above))
		return
	SSliquid.update_surface_above(src)
	SSliquid.update_surface_sink(src)
	above.refresh_submersion()
