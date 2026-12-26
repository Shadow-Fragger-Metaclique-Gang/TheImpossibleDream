/obj/effect/liquid
	icon = LIQUID_ICON
	vis_flags = VIS_INHERIT_PLANE
	icon_state = "together"
	plane = FLOOR_PLANE
	layer = BELOW_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	var/list/trims
	var/shown_key
	var/sheet_dir
	var/datum/liquid/glow

/obj/effect/liquid/Initialize(mapload)
	. = ..()
	alpha = 0
	sheet_dir = pick(GLOB.cardinals)

/obj/effect/liquid/proc/set_glow(datum/liquid/fluid)
	if(!fluid?.glow_range)
		fluid = null
	if(glow == fluid)
		return
	glow = fluid
	if(fluid)
		set_light(fluid.glow_range, 0, fluid.glow_power, l_color = fluid.glow_color)
	else
		set_light(0)

/obj/effect/liquid/Destroy()
	for(var/direction in trims)
		qdel(trims[direction])
	trims = null
	var/turf/here = loc
	if(isturf(here) && here.liquid_overlay == src)
		here.liquid_overlay = null
		if(LIQUID_REACHES(here, MIN_FLUID_VOLUME))
			SSliquid.redraw_queue[here] = TRUE
	return ..()

/obj/effect/liquid/update_icon()
	var/turf/here = loc
	if(!isturf(here))
		return
	var/is_lake_surface = FALSE
	var/turf/bed = here.liquid_bed_below()
	if(bed?.liquid_cell && SSliquid.get_vis_fluid_level(bed) >= FLUID_FULL)
		is_lake_surface = TRUE
	if(!is_lake_surface && !trims)
		return
	for(var/direction in GLOB.cardinals)
		var/needed = FALSE
		if(is_lake_surface)
			var/turf/turf_to_check = get_step(here, direction)
			if(turf_to_check && !isopenspace(turf_to_check) && !istype(turf_to_check, /turf/open/water))
				needed = !(turf_to_check.liquid_cell && SSliquid.get_vis_fluid_level(turf_to_check) >= FLUID_FULL)
		var/key = "[direction]"
		var/obj/effect/liquid_trim/trim = trims?[key]
		if(!needed)
			if(trim?.loc)
				trim.moveToNullspace()
			continue
		if(!trim)
			trim = new /obj/effect/liquid_trim(null, direction)
			LAZYSET(trims, key, trim)
		if(trim.loc != here)
			trim.forceMove(here)

/obj/effect/liquid_trim
	icon = LIQUID_ICON
	vis_flags = VIS_INHERIT_PLANE
	plane = FLOOR_PLANE
	layer = LIQUID_TRIM_LAYER
	alpha = LIQUID_TRIM_ALPHA
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE

/obj/effect/liquid_trim/Initialize(mapload, direction)
	. = ..()
	dir = direction
	switch(direction)
		if(NORTH)
			icon_state = "edge-n"
		if(SOUTH)
			icon_state = "edge-s"
		if(EAST)
			icon_state = "edge-e"
		if(WEST)
			icon_state = "edge-w"

/proc/color_matrix_lightness_mult(power)
	return list(power,0,0,0, 0,power,0,0, 0,0,power,0, 0,0,0,1, 0,0,0,0)

/proc/liquid_stacked_color(hex)
	var/list/tint = color_hex2color_matrix(hex || "#ffffff")
	tint[16] *= LIQUID_SHEET_STACKED_GAIN
	return tint

/turf/proc/ensure_liquid_overlay()
	if(!liquid_overlay)
		liquid_overlay = new(src)
	return liquid_overlay

/turf/proc/is_liquid_bed()
	return FALSE

/datum/controller/subsystem/liquid/proc/get_vis_fluid_level(turf/T, live)
	if(isnull(live))
		live = LIQUID_LEVEL(T)
	var/datum/liquid_cell/cell = T?.liquid_cell
	if(!cell || cell.band < 0)
		return live
	if(cell.band == FLUID_EMPTY && live != FLUID_EMPTY)
		return live
	return cell.band

/datum/controller/subsystem/liquid/proc/cell_vis_liquid(datum/liquid_cell/cell)
	if(!cell || cell.band_mat < 1 || cell.band_mat > length(GLOB.liquid_mat_paths))
		return null
	return GLOB.liquid_types[GLOB.liquid_mat_paths[cell.band_mat]]

/datum/controller/subsystem/liquid/proc/cell_vis_color(datum/liquid_cell/cell)
	if(!cell)
		return null
	if(cell.band_color)
		return cell.band_color
	if(cell.band_rgb)
		var/key = "[cell.band_rgb]"
		var/hex = band_hex[key]
		if(!hex)
			if(length(band_hex) > 4096)
				band_hex = list()
			hex = "#[num2hex(cell.band_rgb, 6)]"
			band_hex[key] = hex
		cell.band_color = hex
		return hex
	var/datum/liquid/fluid = cell_vis_liquid(cell)
	return fluid?.color

/datum/controller/subsystem/liquid/proc/overlay_appearance(state, ndir, ncolor, darken_band, nalpha, nlayer = WATER_OVERLAY_LAYER, nplane = FLOOR_PLANE, stacked = FALSE, key, nicon = LIQUID_ICON)
	if(isnull(key))
		key = "[nicon]|[state]|[ndir]|[ncolor]|[darken_band]|[nalpha]|[nlayer]|[nplane]|[stacked]"
	var/cached = overlay_appearance_cache[key]
	if(cached)
		return cached
	if(length(overlay_appearance_cache) > 512)
		overlay_appearance_cache = list()
	var/static/mutable_appearance/overlay_template
	if(!overlay_template)
		overlay_template = new()
		overlay_template.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		overlay_template.vis_flags = VIS_INHERIT_PLANE
	overlay_template.icon = nicon
	overlay_template.icon_state = state
	overlay_template.dir = ndir
	overlay_template.layer = nlayer
	overlay_template.plane = nplane
	overlay_template.alpha = nalpha
	if(stacked)
		overlay_template.color = liquid_stacked_color(ncolor)
	else if(istext(ncolor) && darken_band > 0)
		overlay_template.color = color_matrix_multiply(color_hex2color_matrix(ncolor), color_matrix_lightness_mult(max(1 - (0.07 * darken_band), 0)))
	else
		overlay_template.color = ncolor
	var/mutable_appearance/copy = new(overlay_template)
	copy.plane = nplane
	cached = copy
	overlay_appearance_cache[key] = cached
	return cached

/datum/controller/subsystem/liquid/proc/apply_overlay_appearance(obj/effect/liquid/overlay, state, ndir, ncolor, darken_band, nalpha, nlayer, nplane, stacked = FALSE, nicon = LIQUID_ICON)
	if(nalpha <= 0)
		if(overlay.alpha)
			overlay.alpha = 0
		overlay.shown_key = null
		return
	var/key = "[nicon]|[state]|[ndir]|[ncolor]|[darken_band]|[nalpha]|[nlayer]|[nplane]|[stacked]"
	if(overlay.shown_key == key)
		return
	overlay.shown_key = key
	overlay.appearance = overlay_appearance(state, ndir, ncolor, darken_band, nalpha, nlayer, nplane, stacked, key, nicon)

/datum/controller/subsystem/liquid/proc/update_cell_image(turf/T)
	if(T.liquid_art || (!draw_all && !LIQUID_DRAWN(T)))
		return
	var/datum/liquid_cell/cell = T.liquid_cell
	var/live_level = LIQUID_LEVEL(T)
	var/fluid_level = get_vis_fluid_level(T, live_level)
	var/turf/below
	if(isopenspace(T))
		below = T.liquid_bed_below()
		if(!below?.liquid_cell || get_vis_fluid_level(below) < FLUID_FULL)
			if(T.liquid_overlay)
				QDEL_NULL(T.liquid_overlay)
			return
	else if(live_level == FLUID_EMPTY && fluid_level == FLUID_EMPTY)
		if(T.liquid_overlay)
			QDEL_NULL(T.liquid_overlay)
		return
	var/obj/effect/liquid/overlay = T.ensure_liquid_overlay()
	var/datum/liquid/sheet = cell_vis_liquid(below ? below.liquid_cell : cell)
	var/ncolor = cell_vis_color(cell)
	if(!ncolor && cell && DEPTH_REACHES(cell.reported_depth, MIN_FLUID_VOLUME))
		var/datum/liquid/most = T.dominant_liquid()
		ncolor = most?.color
		if(!below)
			sheet ||= most

	if(below)
		overlay.set_glow(sheet)
		if(sheet?.sheet_state)
			apply_overlay_appearance(overlay, sheet.sheet_state, overlay.sheet_dir, null, 0, 255, initial(overlay.layer), initial(overlay.plane), FALSE, sheet.sheet_icon)
			overlay.update_icon()
			return
		var/state = "together"
		var/ndir = initial(overlay.dir)
		var/nalpha = 205
		var/flows = below.liquid_cell.flow_dir && below.is_liquid_bed() ? TRUE : FALSE
		if(flows)
			state = "rivermove"
			ndir = below.liquid_cell.flow_dir
			nalpha = 255
		apply_overlay_appearance(overlay, state, ndir, cell_vis_color(below.liquid_cell) || ncolor, 0, nalpha, initial(overlay.layer), initial(overlay.plane), flows)
		overlay.update_icon()
		return

	var/state = "together-NEW"
	var/ndir = initial(overlay.dir)
	if(cell?.flow_dir)
		state = "rivermove"
		ndir = cell.flow_dir
	var/nalpha = 0
	switch(fluid_level)
		if(FLUID_VERY_LOW)
			nalpha = 140
		if(FLUID_LOW)
			nalpha = 160
		if(FLUID_MEDIUM)
			nalpha = 180
		if(FLUID_HIGH)
			nalpha = 205
		if(FLUID_VERY_HIGH)
			nalpha = 230
		if(FLUID_FULL, FLUID_OVERFLOW)
			nalpha = 255
	var/turf/above = sheet?.glow_range && fluid_level >= FLUID_FULL ? GET_TURF_ABOVE(T) : null
	overlay.set_glow(nalpha && above?.liquid_bed_below() != T ? sheet : null)
	if(nalpha && sheet?.sheet_state)
		apply_overlay_appearance(overlay, sheet.sheet_state, overlay.sheet_dir, null, 0, 255, WATER_OVERLAY_LAYER, FLOOR_PLANE, FALSE, sheet.sheet_icon)
		return
	apply_overlay_appearance(overlay, state, ndir, ncolor, fluid_level, nalpha, WATER_OVERLAY_LAYER, FLOOR_PLANE)

/datum/controller/subsystem/liquid/proc/update_surface_above(turf/bed)
	var/turf/above = get_step_multiz(bed, UP)
	if(!above || !isopenspace(above) || (!above.liquid_overlay && !above.liquid_bed_below()))
		return
	update_cell_image(above)
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(above, direction)
		neighbor?.liquid_overlay?.update_icon()

/datum/controller/subsystem/liquid
#ifdef UNIT_TESTS
	var/draw_all = TRUE
#else
	var/draw_all = FALSE
#endif
	var/list/drawn_chunks = list()
	var/list/viewer_chunks = list()
	var/list/watching_clients = list()
	var/list/draw_queue = list()
	var/draw_next = 1
	var/list/draw_block
	var/draw_at = 1
	var/chunks_wide = 0
	var/chunks_high = 0
	var/chunks_per_level = 0
	var/drawn_levels = 0
	var/drawn_wide = 0
	var/drawn_high = 0
	var/next_draw_check = 0
	var/list/band_hex = list()

/datum/controller/subsystem/liquid/proc/size_draw_chunks()
	var/wide = CEILING(world.maxx / LIQUID_DRAW_CHUNK, 1)
	var/high = CEILING(world.maxy / LIQUID_DRAW_CHUNK, 1)
	if(world.maxx == drawn_wide && world.maxy == drawn_high)
		if(drawn_levels < world.maxz)
			drawn_levels = world.maxz
			drawn_chunks.len = chunks_per_level * drawn_levels
		return
	chunks_wide = wide
	chunks_high = high
	chunks_per_level = wide * high
	drawn_wide = world.maxx
	drawn_high = world.maxy
	drawn_levels = world.maxz
	drawn_chunks = new /list(chunks_per_level * drawn_levels)
	viewer_chunks = list()
	watching_clients = list()
	draw_queue = list()
	draw_next = 1
	draw_block = null

/datum/controller/subsystem/liquid/proc/track_viewers()
	next_draw_check = world.time + LIQUID_DRAW_INTERVAL
	size_draw_chunks()
	var/list/absent = watching_clients
	watching_clients = list()
	for(var/client/viewer as anything in GLOB.clients)
		var/turf/eye = get_turf(viewer.eye) || get_turf(viewer.mob)
		if(!eye)
			continue
		absent -= viewer.ckey
		watching_clients += viewer.ckey
		var/list/size = getviewsize(viewer.view)
		watch_from(viewer.ckey, eye, CEILING(max(size[1], size[2]) / 2, 1) + LIQUID_DRAW_MARGIN)
	for(var/key in absent)
		unwatch(key)

/datum/controller/subsystem/liquid/proc/watch_from(key, turf/eye, reach)
	var/west = round((max(eye.x - reach, 1) - 1) / LIQUID_DRAW_CHUNK)
	var/east = round((min(eye.x + reach, world.maxx) - 1) / LIQUID_DRAW_CHUNK)
	var/south = round((max(eye.y - reach, 1) - 1) / LIQUID_DRAW_CHUNK)
	var/north = round((min(eye.y + reach, world.maxy) - 1) / LIQUID_DRAW_CHUNK)
	var/span = "[west] [south] [east] [north] [eye.z]"
	var/list/held = viewer_chunks[key]
	if(held && held[1] == span)
		return
	var/list/taken = list(span)
	for(var/turf/level = GET_TURF_ABOVE(eye) || eye, level, level = GET_TURF_BELOW(level))
		var/base = (level.z - 1) * chunks_per_level
		for(var/cy in south to north)
			for(var/cx in west to east)
				var/chunk = base + cy * chunks_wide + cx + 1
				taken += chunk
				if(!(drawn_chunks[chunk]++))
					draw_queue += chunk
	release_chunks(held)
	viewer_chunks[key] = taken

/datum/controller/subsystem/liquid/proc/unwatch(key)
	release_chunks(viewer_chunks[key])
	viewer_chunks -= key

/datum/controller/subsystem/liquid/proc/release_chunks(list/held)
	for(var/i in 2 to length(held))
		drawn_chunks[held[i]]--

/datum/controller/subsystem/liquid/proc/draw_queued()
	while(TRUE)
		if(!draw_block)
			if(draw_next > length(draw_queue))
				draw_queue = list()
				draw_next = 1
				return
			var/chunk = draw_queue[draw_next++]
			if(!drawn_chunks[chunk])
				continue
			var/within = (chunk - 1) % chunks_per_level
			var/west = (within % chunks_wide) * LIQUID_DRAW_CHUNK + 1
			var/south = round(within / chunks_wide) * LIQUID_DRAW_CHUNK + 1
			var/z = round((chunk - 1) / chunks_per_level) + 1
			draw_block = block(locate(west, south, z), locate(min(west + LIQUID_DRAW_CHUNK - 1, world.maxx), min(south + LIQUID_DRAW_CHUNK - 1, world.maxy), z))
			draw_at = 1
		var/list/turfs = draw_block
		while(draw_at <= length(turfs))
			var/turf/T = turfs[draw_at++]
			if(T.liquid_cell || T.liquid_overlay)
				update_cell_image(T)
			else if(isopenspace(T))
				var/turf/bed = GET_TURF_BELOW(T)
				if(bed?.liquid_cell)
					update_cell_image(T)
			if(!(draw_at % LIQUID_DRAW_TICK_CHECK) && MC_TICK_CHECK)
				return
		draw_block = null
