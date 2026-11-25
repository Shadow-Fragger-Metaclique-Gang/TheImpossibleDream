/obj/effect/liquid
	icon = 'modular_tidi/liquids/icons/liquid.dmi'
	icon_state = "together"
	plane = FLOOR_PLANE
	layer = BELOW_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	var/list/trims
	var/list/current_trim_dirs

/obj/effect/liquid/Initialize(mapload)
	. = ..()
	alpha = 0
	trims = list()
	current_trim_dirs = list()
	for(var/direction in GLOB.cardinals)
		current_trim_dirs["[direction]"] = FALSE

/obj/effect/liquid/Destroy()
	for(var/direction in trims)
		qdel(trims[direction])
	trims = null
	var/turf/here = loc
	if(isturf(here) && here.liquid_overlay == src)
		here.liquid_overlay = null
		if(LIQUID_DEPTH(here) > 0)
			SSliquid.redraw_queue[here] = TRUE
	return ..()

/obj/effect/liquid/update_icon()
	var/turf/here = loc
	if(!isturf(here))
		return
	var/is_lake_surface = FALSE
	if(isopenspace(here))
		var/turf/below = get_step_multiz(here, DOWN)
		if(below?.liquid_cell && SSliquid.get_vis_fluid_level(below) >= FLUID_FULL)
			is_lake_surface = TRUE
	for(var/direction in GLOB.cardinals)
		var/needed = FALSE
		if(is_lake_surface)
			var/turf/turf_to_check = get_step(here, direction)
			if(turf_to_check && !isopenspace(turf_to_check) && !istype(turf_to_check, /turf/open/water))
				needed = !(turf_to_check.liquid_cell && SSliquid.get_vis_fluid_level(turf_to_check) >= FLUID_FULL)
		var/key = "[direction]"
		if(current_trim_dirs[key] == needed)
			continue
		current_trim_dirs[key] = needed
		if(!needed)
			var/obj/effect/liquid_trim/gone = trims[key]
			gone?.moveToNullspace()
			continue
		if(!trims[key])
			trims[key] = new /obj/effect/liquid_trim(null, direction)
		var/obj/effect/liquid_trim/shown = trims[key]
		shown.forceMove(here)

/obj/effect/liquid_trim
	icon = 'modular_tidi/liquids/icons/liquid.dmi'
	plane = GAME_PLANE_HIGHEST
	layer = ABOVE_MOB_LAYER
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

/datum/controller/subsystem/liquid/proc/cell_vis_color(datum/liquid_cell/cell)
	if(!cell)
		return null
	if(cell.band_color)
		return cell.band_color
	if(cell.band_mat < 1 || cell.band_mat > length(GLOB.liquid_mat_paths))
		return null
	var/datum/liquid/fluid = GLOB.liquid_types[GLOB.liquid_mat_paths[cell.band_mat]]
	return fluid?.color

/datum/controller/subsystem/liquid/proc/overlay_appearance(state, ndir, ncolor, darken_band, nalpha)
	var/key = "[state]|[ndir]|[ncolor]|[darken_band]|[nalpha]"
	var/cached = overlay_appearance_cache[key]
	if(cached)
		return cached
	if(length(overlay_appearance_cache) > 512)
		overlay_appearance_cache = list()
	var/static/image/template
	if(!template)
		template = new()
		template.icon = 'modular_tidi/liquids/icons/liquid.dmi'
		template.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	template.icon_state = state
	template.dir = ndir
	if(istext(ncolor) && darken_band > 0)
		template.color = color_matrix_multiply(color_hex2color_matrix(ncolor), color_matrix_lightness_mult(max(1 - (0.07 * darken_band), 0)))
	else
		template.color = ncolor
	template.alpha = nalpha
	cached = template.appearance
	overlay_appearance_cache[key] = cached
	return cached

/datum/controller/subsystem/liquid/proc/apply_overlay_appearance(obj/effect/liquid/overlay, state, ndir, ncolor, darken_band, nalpha, nlayer, nplane)
	if(nalpha <= 0)
		overlay.alpha = 0
		return
	overlay.appearance = overlay_appearance(state, ndir, ncolor, darken_band, nalpha)
	overlay.layer = nlayer
	overlay.plane = nplane

/datum/controller/subsystem/liquid/proc/update_cell_image(turf/T)
	if(istype(T, /turf/open/water))
		return
	var/datum/liquid_cell/cell = T.liquid_cell
	var/live_level = LIQUID_LEVEL(T)
	if(!T.liquid_overlay && live_level == FLUID_EMPTY && !isopenspace(T))
		return
	var/obj/effect/liquid/overlay = T.ensure_liquid_overlay()
	var/ncolor = cell_vis_color(cell)
	if(!ncolor && cell?.depth)
		var/datum/liquid/most = T.dominant_liquid()
		ncolor = most?.color
	var/fluid_level = get_vis_fluid_level(T, live_level)

	if(isopenspace(T))
		var/turf/below = get_step_multiz(T, DOWN)
		if(below?.liquid_cell && get_vis_fluid_level(below) >= FLUID_FULL)
			var/state = "together"
			var/ndir = initial(overlay.dir)
			if(below.liquid_cell.flow_dir && below.is_liquid_bed())
				state = "rivermove"
				ndir = below.liquid_cell.flow_dir
			apply_overlay_appearance(overlay, state, ndir, cell_vis_color(below.liquid_cell) || ncolor, 0, 205, overlay.layer, overlay.plane)
		else
			apply_overlay_appearance(overlay, overlay.icon_state, overlay.dir, null, 0, 0, overlay.layer, overlay.plane)
		overlay.update_icon()
		return

	var/state = "together-NEW"
	var/ndir = initial(overlay.dir)
	if(cell?.flow_dir)
		state = "rivermove"
		ndir = cell.flow_dir
	var/nlayer = WATER_OVERLAY_LAYER
	var/nplane = FLOOR_PLANE
	if((fluid_level >= FLUID_FULL && isopenspace(get_step_multiz(T, UP))) || T.is_liquid_bed())
		nlayer = ABOVE_MOB_LAYER
		nplane = GAME_PLANE_HIGHEST
	var/nalpha = 0
	switch(fluid_level)
		if(FLUID_VERY_LOW)
			nalpha = 200
		if(FLUID_LOW)
			nalpha = 211
		if(FLUID_MEDIUM)
			nalpha = 222
		if(FLUID_HIGH)
			nalpha = 233
		if(FLUID_VERY_HIGH)
			nalpha = 244
		if(FLUID_FULL, FLUID_OVERFLOW)
			nalpha = 255
	apply_overlay_appearance(overlay, state, ndir, ncolor, fluid_level, nalpha, nlayer, nplane)

/datum/controller/subsystem/liquid/proc/update_surface_above(turf/bed)
	var/turf/above = get_step_multiz(bed, UP)
	if(!above || !isopenspace(above))
		return
	update_cell_image(above)
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(above, direction)
		neighbor?.liquid_overlay?.update_icon()

/datum/controller/subsystem/liquid/proc/get_pool(turf/T)
	if(LIQUID_DEPTH(T) < MIN_FLUID_VOLUME || !live)
		return list(T)
	var/list/raw = call_ext(IMPOSSIBLE_RUST, "byond:liquid_pool_cells")(T.x, T.y, T.z)
	if(!islist(raw))
		liquid_check(raw, "liquid_pool_cells")
		return list(T)
	var/list/pool = list()
	for(var/i = 1, i + 2 <= length(raw), i += 3)
		var/turf/member = locate(raw[i], raw[i + 1], raw[i + 2])
		if(member)
			pool += member
	return length(pool) ? pool : list(T)

/datum/controller/subsystem/liquid/proc/get_pool_average(list/pool)
	if(!length(pool))
		return 0
	var/total = 0
	for(var/turf/T as anything in pool)
		total += LIQUID_DEPTH(T)
	return total / length(pool)

/datum/controller/subsystem/liquid/proc/get_pool_size(turf/T)
	if(LIQUID_DEPTH(T) < MIN_FLUID_VOLUME || !live)
		return 1
	var/list/stats = call_ext(IMPOSSIBLE_RUST, "byond:liquid_pool_stats")(T.x, T.y, T.z)
	if(islist(stats) && length(stats))
		return stats[1]
	return 1
