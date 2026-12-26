#define LIQDBG_TOP_POOLS 15
#define LIQDBG_LIST_CAP 25
#define LIQDBG_BODY_CAP 4000
#define LIQDBG_STATUS_INTERVAL (2 SECONDS)
#define LIQDBG_OVERLAY_INTERVAL (1 SECONDS)
#define LIQDBG_HIGHLIGHT_TIME (8 SECONDS)

/world/AVerbsDebug()
	. = ..()
	. += /client/proc/debug_liquids
	. += /client/proc/liquid_status

/proc/liquid_status_values(status)
	var/list/values = list()
	if(!istext(status))
		return values
	for(var/part in splittext(status, ";"))
		var/list/pair = splittext(part, "=")
		if(length(pair) == 2)
			values[pair[1]] = text2num(pair[2])
	return values

/proc/liquid_band_name(level)
	var/static/list/names = list("empty", "very low", "low", "medium", "high", "very high", "full", "overflow")
	return names[clamp(level, FLUID_EMPTY, FLUID_OVERFLOW) + 1]

/proc/liquid_name(key)
	var/datum/liquid/fluid = GLOB.liquid_types[key]
	return fluid ? fluid.name : "none"

/datum/controller/subsystem/liquid/proc/status_lines()
	var/fixed = length(subtypesof(/datum/liquid))
	return list(
		"Library: [GLOB.impossible_rust_version || "not loaded"]",
		"Engine: [live ? "live, [world.maxx]x[world.maxy]x[engine_zn][tick_in_flight ? ", tick in flight" : ""]" : "off"]",
		"Liquids: [fixed] fixed, [length(GLOB.liquid_mat_paths) - fixed] spilled, [length(pending_mats)] awaiting registration",
		"Wet turfs: [wet_count], drying ground: [length(wet_ground)], reactive: [length(reactive_turfs)], currents: [length(currents)]",
		"Sources: [length(sources)], sinks: [length(sinks)]",
		"Backlog: [delta_backlog] deltas, [length(pending_edits) / 6] buffered edits, [length(idle_queries)] queued queries",
	)

/client
	var/datum/liquid_debug_view/liquid_debug

/client/proc/liquid_status()
	set category = "Debug"
	set name = "Liquid Status"
	if(!check_rights(R_DEBUG))
		return
	to_chat(src, span_notice(jointext(SSliquid.status_lines(), "<br>")))
	SSliquid.query_engine("liquid_status", list(), CALLBACK(src, PROC_REF(report_liquid_engine)))

/client/proc/report_liquid_engine(status)
	to_chat(src, span_notice("Liquid engine: [status ? replacetext(status, ";", ", ") : "offline"]"))

/client/proc/debug_liquids()
	set category = "Debug"
	set name = "Debug Liquids"
	if(!check_rights(R_DEBUG))
		return
	if(QDELETED(liquid_debug))
		liquid_debug = new(src)
	liquid_debug.ui_interact(mob)

/datum/liquid_debug_view
	var/client/viewer
	var/turf/selected
	var/tool = "none"
	var/paint_mode = "add"
	var/brush_size = 0
	var/brush_str = 25
	var/sel_fluid = WATER
	var/overlay_on = FALSE
	var/overlay_range = 12
	var/list/overlay_images = list()
	var/turf/last_paint
	var/list/highlight_images = list()
	var/list/pool_rows = list()
	var/pool_count = 0
	var/list/pool_stats
	var/list/engine_stats = list()
	var/last_mass
	var/mass_delta = 0
	var/status_next = 0
	var/status_pending = FALSE
	var/flow_dir_choice = 0
	var/flow_apply_mode = "brush"
	var/list/flow_selection = list()
	var/flow_selection_capped = FALSE
	var/list/selection_images = list()

/datum/liquid_debug_view/New(client/C)
	viewer = C

/datum/liquid_debug_view/Destroy()
	cleanup()
	if(viewer?.liquid_debug == src)
		viewer.liquid_debug = null
	viewer = null
	return ..()

/datum/liquid_debug_view/ui_state(mob/user)
	return ADMIN_STATE(R_DEBUG)

/datum/liquid_debug_view/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "LiquidDebug")
		ui.open()

/datum/liquid_debug_view/ui_close(mob/user)
	. = ..()
	qdel(src)

/datum/liquid_debug_view/proc/cleanup()
	overlay_on = FALSE
	clear_overlay()
	clear_highlights()
	clear_flow_selection()
	set_tool("none")
	selected = null

/datum/liquid_debug_view/proc/request_status()
	status_next = world.time + LIQDBG_STATUS_INTERVAL
	status_pending = TRUE
	SSliquid.query_engine("liquid_status", list(), CALLBACK(src, PROC_REF(status_received)))

/datum/liquid_debug_view/proc/status_received(status)
	status_pending = FALSE
	if(QDELETED(src))
		return
	engine_stats = liquid_status_values(status)
	var/mass = engine_stats["mass"]
	if(isnull(mass))
		return
	if(!isnull(last_mass))
		mass_delta = mass - last_mass
	last_mass = mass

/datum/liquid_debug_view/ui_data(mob/user)
	if(world.time >= status_next && !status_pending)
		request_status()
	var/list/data = list()
	data["engine"] = list(
		"ready" = SSliquid.live,
		"library" = GLOB.impossible_rust_version,
		"mass" = engine_stats["mass"],
		"mass_delta" = mass_delta,
		"drained" = engine_stats["drained"],
		"deficit" = engine_stats["deficit"],
		"active" = engine_stats["active"],
		"sleeping" = engine_stats["sleeping"],
		"staged" = engine_stats["backlog"],
		"mats" = length(GLOB.liquid_mat_paths),
		"pending_mats" = length(SSliquid.pending_mats),
		"backlog" = SSliquid.delta_backlog,
		"pending_edits" = length(SSliquid.pending_edits) / 6,
		"wet" = SSliquid.wet_count,
		"reactive" = length(SSliquid.reactive_turfs),
		"currents" = length(SSliquid.currents),
		"sources" = length(SSliquid.sources),
		"sinks" = length(SSliquid.sinks),
	)

	var/list/fluids = list()
	for(var/key in GLOB.liquid_types)
		var/datum/liquid/fluid = GLOB.liquid_types[key]
		fluids += list(list("name" = fluid.name, "path" = "[key]", "color" = fluid.color || "#5096ff"))
	data["fluids"] = fluids

	data["tool"] = tool
	data["paint_mode"] = paint_mode
	data["brush_size"] = brush_size
	data["brush_str"] = brush_str
	data["sel_fluid"] = "[sel_fluid]"
	data["overlay_on"] = overlay_on
	data["overlay_range"] = overlay_range
	data["flow_dir_choice"] = flow_dir_choice
	data["flow_apply_mode"] = flow_apply_mode
	data["flow_selected"] = length(flow_selection)
	data["flow_capped"] = flow_selection_capped
	data["cell"] = selected ? cell_data(selected) : null
	data["pool"] = pool_stats
	data["pools"] = pool_rows
	data["pool_count"] = pool_count
	data["source_list"] = endpoint_rows(SSliquid.sources, TRUE)
	data["source_total"] = length(SSliquid.sources)
	data["sink_list"] = endpoint_rows(SSliquid.sinks, FALSE)
	data["sink_total"] = length(SSliquid.sinks)
	return data

/datum/liquid_debug_view/proc/cell_data(turf/T)
	var/datum/liquid_cell/cell = T.liquid_cell
	var/list/volumes = list()
	var/list/amounts = T.liquid_amounts()
	for(var/key in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[key]
		volumes += list(list("name" = fluid?.name || "[key]", "color" = fluid?.color || "#5096ff", "amount" = amounts[key]))
	var/turf/open/O = T
	var/is_open = istype(O)
	return list(
		"x" = T.x,
		"y" = T.y,
		"z" = T.z,
		"turf_type" = "[T.type]",
		"depth" = LIQUID_DEPTH(T),
		"band" = liquid_band_name(LIQUID_LEVEL(T)),
		"vis_band" = cell && cell.band >= 0 ? liquid_band_name(cell.band) : "uncommitted",
		"synced" = cell?.synced,
		"source_rate" = cell?.source_rate || 0,
		"source_liquid" = liquid_name(cell?.source_type),
		"sink_rate" = cell?.sink_rate || 0,
		"basin_level" = cell?.basin_level || 0,
		"basin_liquid" = liquid_name(cell?.basin_type),
		"flow_dir" = cell?.flow_dir ? dir2text(cell.flow_dir) : "none",
		"doused" = cell?.doused,
		"reactive" = !!SSliquid.reactive_turfs[T],
		"current" = !!SSliquid.currents[T],
		"tier" = T.water_tier(),
		"wetness" = is_open ? O.wetness : 0,
		"max_wetness" = is_open ? O.max_wetness : 0,
		"absorption" = is_open ? O.liquid_absorption : 0,
		"volumes" = volumes,
	)

/datum/liquid_debug_view/proc/endpoint_rows(list/endpoints, sources)
	var/list/rows = list()
	for(var/turf/T as anything in endpoints)
		if(length(rows) >= LIQDBG_LIST_CAP)
			break
		var/datum/liquid_cell/cell = T.liquid_cell
		rows += list(list(
			"x" = T.x,
			"y" = T.y,
			"z" = T.z,
			"rate" = sources ? cell?.source_rate : cell?.sink_rate,
			"liquid" = sources ? liquid_name(cell?.source_type) : null,
			"depth" = LIQUID_DEPTH(T),
		))
	return rows

/datum/liquid_debug_view/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	switch(action)
		if("set_tool")
			set_tool(params["tool"])
		if("set_paint_mode")
			if(params["mode"] in list("add", "erase", "set", "clear", "source", "sink", "endpoint_clear"))
				paint_mode = params["mode"]
		if("set_brush_size")
			brush_size = clamp(round(text2num(params["value"])), 0, 6)
		if("set_brush_str")
			brush_str = clamp(round(text2num(params["value"])), 1, MAX_FLUID_VOLUME)
		if("set_fluid")
			var/key = text2path(params["path"])
			if(GLOB.liquid_types[key])
				sel_fluid = key
		if("toggle_overlay")
			overlay_on = !overlay_on
			if(overlay_on)
				refresh_overlay()
			else
				clear_overlay()
		if("set_overlay_range")
			overlay_range = clamp(round(text2num(params["value"])), 4, 20)
		if("inspect_here")
			select_turf(get_turf(viewer?.mob))
		if("jump_to_selected")
			if(selected && viewer?.mob)
				viewer.mob.forceMove(selected)
		if("jump_to")
			var/turf/T = locate(text2num(params["x"]), text2num(params["y"]), text2num(params["z"]))
			if(T && viewer?.mob)
				viewer.mob.forceMove(T)
				select_turf(T)
		if("analyze_pool")
			analyze_pool(selected, FALSE)
		if("highlight_pool")
			analyze_pool(selected, TRUE)
		if("scan_pools")
			scan_pools()
		if("select_pool")
			var/turf/T = locate(text2num(params["x"]), text2num(params["y"]), text2num(params["z"]))
			if(T)
				select_turf(T)
				analyze_pool(T, TRUE)
		if("clear_cell")
			if(selected)
				paint_turf(selected, "clear", 0)
		if("add_to_cell")
			if(selected)
				paint_turf(selected, "add", clamp(round(text2num(params["amount"]) || brush_str), 1, MAX_FLUID_VOLUME))
		if("set_flow_dir_choice")
			var/new_dir = round(text2num(params["value"]))
			if(!new_dir || (new_dir in GLOB.alldirs))
				flow_dir_choice = new_dir
		if("set_flow_mode")
			if(params["mode"] in list("brush", "body"))
				flow_apply_mode = params["mode"]
		if("flow_apply")
			apply_flow_to_selection()
		if("flow_deselect")
			clear_flow_selection()
		else
			return FALSE
	return TRUE

/datum/liquid_debug_view/proc/set_tool(new_tool)
	if(!(new_tool in list("none", "inspect", "paint", "flow")))
		return
	tool = new_tool
	last_paint = null
	if(tool != "flow")
		clear_flow_selection()
	if(!viewer)
		return
	if(tool == "none")
		UnregisterSignal(viewer, COMSIG_CLIENT_MOUSEDRAG)
		if(viewer.click_intercept == src)
			viewer.click_intercept = null
			viewer.mouse_pointer_icon = null
			viewer.mob?.update_mouse_pointer()
		return
	viewer.click_intercept = src
	viewer.mouse_pointer_icon = 'icons/effects/mousemice/human_looking.dmi'
	RegisterSignal(viewer, COMSIG_CLIENT_MOUSEDRAG, PROC_REF(on_mouse_drag), TRUE)

/datum/liquid_debug_view/proc/select_turf(turf/T)
	selected = T
	pool_stats = null

/datum/liquid_debug_view/proc/InterceptClickOn(mob/user, params, atom/A)
	var/list/modifiers = params2list(params)
	if(modifiers["right"])
		set_tool("none")
		SStgui.update_uis(src)
		return TRUE
	if(istype(A, /atom/movable/screen))
		return FALSE
	var/turf/T = get_turf(A)
	if(!T)
		return TRUE
	switch(tool)
		if("inspect")
			select_turf(T)
		if("paint")
			last_paint = T
			apply_brush(T)
		if("flow")
			if(flow_apply_mode == "body")
				select_water_body(T)
			else
				last_paint = T
				apply_flow_brush(T)
	SStgui.update_uis(src)
	return TRUE

/datum/liquid_debug_view/proc/on_mouse_drag(client/source, src_object, atom/over_object, src_location, over_location, src_control, over_control, params)
	SIGNAL_HANDLER
	if(tool != "paint" && !(tool == "flow" && flow_apply_mode == "brush"))
		return
	var/turf/T = get_turf(over_object)
	if(!T || T == last_paint)
		return
	last_paint = T
	if(tool == "paint")
		apply_brush(T)
	else
		apply_flow_brush(T)

/datum/liquid_debug_view/proc/brush_turfs(turf/center)
	var/list/turfs = list()
	var/reach = brush_size * brush_size + 1
	for(var/turf/open/T in RANGE_TURFS(brush_size, center))
		var/dx = T.x - center.x
		var/dy = T.y - center.y
		if(dx * dx + dy * dy <= reach)
			turfs += T
	return turfs

/datum/liquid_debug_view/proc/apply_brush(turf/center)
	for(var/turf/T as anything in brush_turfs(center))
		paint_turf(T, paint_mode, brush_str)

/datum/liquid_debug_view/proc/paint_turf(turf/T, mode, amount)
	if(!isopenturf(T) || T.density)
		return
	var/basin = T.liquid_cell?.basin_level
	switch(mode)
		if("add")
			if(!basin)
				T.add_liquid(sel_fluid, amount)
		if("erase")
			if(!basin)
				var/list/amounts = T.liquid_amounts()
				for(var/key in amounts)
					T.take_liquid(key, amount)
		if("set")
			if(!basin)
				T.clear_liquids()
				T.set_liquid(sel_fluid, amount)
		if("clear")
			if(!basin)
				T.clear_liquids()
		if("source")
			T.remove_liquid_source()
			T.make_liquid_source(amount, sel_fluid)
		if("sink")
			T.remove_liquid_sink()
			T.make_liquid_sink(amount)
		if("endpoint_clear")
			T.remove_liquid_source()
			T.remove_liquid_sink()

/datum/liquid_debug_view/proc/analyze_pool(turf/T, highlight)
	if(!T)
		return
	SSliquid.query_engine("liquid_pool_cells", list(T.x, T.y, T.z), CALLBACK(src, PROC_REF(pool_received), T, highlight))

/datum/liquid_debug_view/proc/pool_received(turf/origin, highlight, list/raw)
	if(QDELETED(src) || origin != selected)
		return
	if(!islist(raw))
		pool_stats = null
		return
	var/list/pool = list()
	for(var/i = 1, i + 2 <= length(raw), i += 3)
		var/turf/member = locate(raw[i], raw[i + 1], raw[i + 2])
		if(member)
			pool += member
	if(!length(pool))
		pool_stats = null
		return
	var/total = 0
	var/low = INFINITY
	var/high = 0
	var/list/liquid_totals = list()
	var/sampled = 0
	for(var/turf/P as anything in pool)
		var/depth = LIQUID_DEPTH(P)
		total += depth
		low = min(low, depth)
		high = max(high, depth)
		if(sampled++ < LIQDBG_BODY_CAP)
			var/list/amounts = P.liquid_amounts()
			for(var/key in amounts)
				liquid_totals[key] += amounts[key]
	var/dominant
	for(var/key in liquid_totals)
		if(!dominant || liquid_totals[key] > liquid_totals[dominant])
			dominant = key
	pool_stats = list(
		"count" = length(pool),
		"total" = total,
		"avg" = round(total / length(pool), 0.1),
		"min" = low,
		"max" = high,
		"dominant" = liquid_name(dominant),
		"sampled" = min(sampled, LIQDBG_BODY_CAP),
	)
	if(highlight)
		highlight_pool(pool)
	SStgui.update_uis(src)

/datum/liquid_debug_view/proc/scan_pools()
	SSliquid.query_engine("liquid_pools", list(LIQDBG_TOP_POOLS), CALLBACK(src, PROC_REF(pools_received)))

/datum/liquid_debug_view/proc/pools_received(list/raw)
	if(QDELETED(src))
		return
	pool_rows = list()
	pool_count = 0
	if(!islist(raw) || !length(raw))
		return
	pool_count = raw[1]
	for(var/i = 2, i + 4 <= length(raw), i += 5)
		var/count = raw[i + 3]
		var/total = raw[i + 4]
		pool_rows += list(list("x" = raw[i], "y" = raw[i + 1], "z" = raw[i + 2], "count" = count, "total" = total, "avg" = round(total / max(count, 1), 0.1)))
	SStgui.update_uis(src)

/datum/liquid_debug_view/proc/overlay_label(turf/T)
	var/datum/liquid_cell/cell = T.liquid_cell
	var/depth = LIQUID_DEPTH(T)
	var/color = "#b0b0b8"
	switch(depth)
		if(21 to 40)
			color = "#5096ff"
		if(41 to 60)
			color = "#50c8ff"
		if(61 to 95)
			color = "#a090e0"
		if(96 to INFINITY)
			color = "#ff6868"
	var/label = "[depth]"
	if(cell.source_rate)
		label += "<font color='#5fdc80'>+[cell.source_rate]</font>"
	if(cell.sink_rate)
		label += "<font color='#ff6868'>-[cell.sink_rate]</font>"
	if(cell.basin_level)
		label += "<font color='#50c8ff'>=[cell.basin_level]</font>"
	switch(cell.flow_dir)
		if(NORTH)
			label += "^"
		if(SOUTH)
			label += "v"
		if(EAST)
			label += ">"
		if(WEST)
			label += "<"
	return "<center><span style=\"font-family: 'Small Fonts'; font-size: 7pt; color: [color];\">[label]</span></center>"

/datum/liquid_debug_view/proc/refresh_overlay()
	clear_overlay()
	if(!overlay_on || !viewer?.mob)
		return
	var/turf/center = get_turf(viewer.mob)
	if(center)
		for(var/turf/T as anything in RANGE_TURFS(overlay_range, center))
			var/datum/liquid_cell/cell = T.liquid_cell
			if(!cell || (!DEPTH_REACHES(cell.reported_depth, MIN_FLUID_VOLUME) && !cell.source_rate && !cell.sink_rate))
				continue
			var/image/I = image(null, T)
			I.plane = POINT_PLANE
			I.maptext_width = 32
			I.maptext_height = 16
			I.maptext = overlay_label(T)
			overlay_images += I
		viewer.images += overlay_images
	addtimer(CALLBACK(src, PROC_REF(refresh_overlay)), LIQDBG_OVERLAY_INTERVAL, TIMER_UNIQUE)

/datum/liquid_debug_view/proc/clear_overlay()
	if(viewer)
		viewer.images -= overlay_images
	overlay_images = list()

/datum/liquid_debug_view/proc/tint_images(list/turfs, tint, outline)
	var/list/images = list()
	for(var/turf/T as anything in turfs)
		if(length(images) >= LIQDBG_BODY_CAP)
			break
		var/image/I = image(null, T)
		I.appearance = T.appearance
		I.override = TRUE
		I.color = tint
		if(outline)
			I.filters = filter(type = "outline", size = 1, color = outline)
		images += I
	if(viewer)
		viewer.images += images
	return images

/datum/liquid_debug_view/proc/highlight_pool(list/pool)
	clear_highlights()
	if(!viewer || !length(pool))
		return
	highlight_images = tint_images(pool, "#8878c8")
	addtimer(CALLBACK(src, PROC_REF(clear_highlights)), LIQDBG_HIGHLIGHT_TIME, TIMER_UNIQUE | TIMER_OVERRIDE)

/datum/liquid_debug_view/proc/clear_highlights()
	if(viewer)
		viewer.images -= highlight_images
	highlight_images = list()

/datum/liquid_debug_view/proc/set_turf_flow(turf/T, new_dir)
	if(!isopenturf(T))
		return
	T.set_liquid_flow(new_dir)
	SSliquid.update_cell_image(T)

/datum/liquid_debug_view/proc/apply_flow_brush(turf/center)
	for(var/turf/T as anything in brush_turfs(center))
		set_turf_flow(T, flow_dir_choice)

/datum/liquid_debug_view/proc/is_water_body_member(turf/T)
	return T && (LIQUID_REACHES(T, MIN_FLUID_VOLUME) || istype(T, /turf/open/water))

/datum/liquid_debug_view/proc/select_water_body(turf/origin)
	clear_flow_selection()
	if(isopenspace(origin))
		var/turf/below = GET_TURF_BELOW(origin)
		if(is_water_body_member(below))
			origin = below
	if(!is_water_body_member(origin))
		return
	var/list/seen = list()
	seen[origin] = TRUE
	flow_selection += origin
	var/i = 1
	while(i <= length(flow_selection))
		var/turf/T = flow_selection[i++]
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(T, direction)
			if(!neighbor || seen[neighbor] || !is_water_body_member(neighbor))
				continue
			seen[neighbor] = TRUE
			if(length(flow_selection) >= LIQDBG_BODY_CAP)
				flow_selection_capped = TRUE
				break
			flow_selection += neighbor
	refresh_selection_images()

/datum/liquid_debug_view/proc/apply_flow_to_selection()
	for(var/turf/T as anything in flow_selection)
		set_turf_flow(T, flow_dir_choice)
	refresh_selection_images()

/datum/liquid_debug_view/proc/refresh_selection_images()
	if(viewer)
		viewer.images -= selection_images
	selection_images = tint_images(flow_selection, "#a99ae0", "#a090e0")

/datum/liquid_debug_view/proc/clear_flow_selection()
	if(viewer)
		viewer.images -= selection_images
	selection_images = list()
	flow_selection = list()
	flow_selection_capped = FALSE

#undef LIQDBG_TOP_POOLS
#undef LIQDBG_LIST_CAP
#undef LIQDBG_BODY_CAP
#undef LIQDBG_STATUS_INTERVAL
#undef LIQDBG_OVERLAY_INTERVAL
#undef LIQDBG_HIGHLIGHT_TIME
