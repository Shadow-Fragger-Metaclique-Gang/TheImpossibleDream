/obj/effect/liquid
	icon = 'modular_tidi/liquids/icons/liquid.dmi'
	vis_flags = VIS_INHERIT_PLANE
	icon_state = "together"
	plane = FLOOR_PLANE
	layer = BELOW_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	anchored = TRUE
	var/list/trims
	var/list/current_trim_dirs
	var/shown_key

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
	var/turf/bed = here.liquid_bed_below()
	if(bed?.liquid_cell && SSliquid.get_vis_fluid_level(bed) >= FLUID_FULL)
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

/datum/controller/subsystem/liquid/proc/cell_vis_color(datum/liquid_cell/cell)
	if(!cell)
		return null
	if(cell.band_color)
		return cell.band_color
	if(cell.band_mat < 1 || cell.band_mat > length(GLOB.liquid_mat_paths))
		return null
	var/datum/liquid/fluid = GLOB.liquid_types[GLOB.liquid_mat_paths[cell.band_mat]]
	return fluid?.color

/datum/controller/subsystem/liquid/proc/overlay_appearance(state, ndir, ncolor, darken_band, nalpha, nlayer = WATER_OVERLAY_LAYER, nplane = FLOOR_PLANE, stacked = FALSE, key)
	if(isnull(key))
		key = "[state]|[ndir]|[ncolor]|[darken_band]|[nalpha]|[nlayer]|[nplane]|[stacked]"
	var/cached = overlay_appearance_cache[key]
	if(cached)
		return cached
	if(length(overlay_appearance_cache) > 512)
		overlay_appearance_cache = list()
	var/static/mutable_appearance/overlay_template
	if(!overlay_template)
		overlay_template = new()
		overlay_template.icon = 'modular_tidi/liquids/icons/liquid.dmi'
		overlay_template.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		overlay_template.vis_flags = VIS_INHERIT_PLANE
	overlay_template.icon_state = state
	overlay_template.dir = ndir
	overlay_template.layer = nlayer
	overlay_template.plane = nplane
	if(stacked)
		overlay_template.color = liquid_stacked_color(ncolor)
	else if(istext(ncolor) && darken_band > 0)
		overlay_template.color = color_matrix_multiply(color_hex2color_matrix(ncolor), color_matrix_lightness_mult(max(1 - (0.07 * darken_band), 0)))
	else
		overlay_template.color = ncolor
	overlay_template.alpha = nalpha
	var/mutable_appearance/copy = new(overlay_template)
	copy.plane = nplane
	cached = copy
	overlay_appearance_cache[key] = cached
	return cached

/datum/controller/subsystem/liquid/proc/apply_overlay_appearance(obj/effect/liquid/overlay, state, ndir, ncolor, darken_band, nalpha, nlayer, nplane, stacked = FALSE)
	if(nalpha <= 0)
		if(overlay.alpha)
			overlay.alpha = 0
		overlay.shown_key = null
		return
	var/key = "[state]|[ndir]|[ncolor]|[darken_band]|[nalpha]|[nlayer]|[nplane]|[stacked]"
	if(overlay.shown_key == key)
		return
	overlay.shown_key = key
	overlay.appearance = overlay_appearance(state, ndir, ncolor, darken_band, nalpha, nlayer, nplane, stacked, key)

/datum/controller/subsystem/liquid/proc/update_cell_image(turf/T)
	if(T.liquid_art)
		return
	var/datum/liquid_cell/cell = T.liquid_cell
	var/live_level = LIQUID_LEVEL(T)
	var/fluid_level = get_vis_fluid_level(T, live_level)
	if(live_level == FLUID_EMPTY && fluid_level == FLUID_EMPTY && !isopenspace(T))
		if(T.liquid_overlay)
			QDEL_NULL(T.liquid_overlay)
		return
	var/obj/effect/liquid/overlay = T.ensure_liquid_overlay()
	var/ncolor = cell_vis_color(cell)
	if(!ncolor && cell?.depth)
		var/datum/liquid/most = T.dominant_liquid()
		ncolor = most?.color

	if(isopenspace(T))
		var/turf/below = T.liquid_bed_below()
		if(below?.liquid_cell && get_vis_fluid_level(below) >= FLUID_FULL)
			var/state = "together"
			var/ndir = initial(overlay.dir)
			var/nalpha = 205
			var/flows = below.liquid_cell.flow_dir && below.is_liquid_bed() ? TRUE : FALSE
			if(flows)
				state = "rivermove"
				ndir = below.liquid_cell.flow_dir
				nalpha = 255
			apply_overlay_appearance(overlay, state, ndir, cell_vis_color(below.liquid_cell) || ncolor, 0, nalpha, initial(overlay.layer), initial(overlay.plane), flows)
		else
			apply_overlay_appearance(overlay, overlay.icon_state, overlay.dir, null, 0, 0, initial(overlay.layer), initial(overlay.plane))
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
	apply_overlay_appearance(overlay, state, ndir, ncolor, fluid_level, nalpha, WATER_OVERLAY_LAYER, FLOOR_PLANE)

/datum/controller/subsystem/liquid/proc/update_surface_above(turf/bed)
	var/turf/above = get_step_multiz(bed, UP)
	if(!above || !isopenspace(above) || (!above.liquid_overlay && !above.liquid_bed_below()))
		return
	update_cell_image(above)
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(above, direction)
		neighbor?.liquid_overlay?.update_icon()
