/mob/living
	var/submersion_level = SUBMERSION_NONE
	var/submersion_depth = 0
	var/underwater_bobbing = FALSE

/atom/movable
	var/obj/effect/waterline/waterline_overlay

/obj
	var/submersion_tiled = FALSE
	var/submersion_cut = FALSE
	var/submersion_waterline
	var/submersion_simple

/obj/structure/table
	submersion_tiled = TRUE

/obj/effect/waterline
	name = ""
	layer = FLOAT_LAYER
	plane = FLOAT_PLANE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	appearance_flags = RESET_COLOR|RESET_ALPHA|RESET_TRANSFORM

/datum/controller/subsystem/liquid
	var/list/icon_half_heights = list()

/turf/proc/holds_up_swimmers()
	if(platform_atom_count > 0)
		return TRUE
	for(var/obj/structure/S in src)
		if(S.obj_flags & BLOCK_Z_OUT_DOWN)
			return TRUE
	return FALSE

/turf/proc/fluid_depth()
	if(isopenspace(src))
		var/turf/below = GET_TURF_BELOW(src)
		return below ? below.fluid_depth() : 0
	return LIQUID_DEPTH(src)

/turf/open/water/fluid_depth()
	var/tier = water_tier()
	if(tier <= 1)
		return 0
	return tier >= 3 ? MAX_FLUID_VOLUME : 85

/mob/living/proc/compute_submersion_level()
	var/turf/T = loc
	if(!isturf(T) || is_floor_hazard_immune())
		return SUBMERSION_NONE
	var/prone = !(mobility_flags & MOBILITY_STAND)
	if(istype(T, /turf/open/water))
		if(T.water_tier() <= 1 || T.holds_up_swimmers())
			return SUBMERSION_NONE
		return prone ? SUBMERSION_FULL : SUBMERSION_PARTIAL
	if(isopenspace(T))
		if(T.holds_up_swimmers())
			return SUBMERSION_NONE
		var/turf/below = GET_TURF_BELOW(T)
		if(!below || below.fluid_depth() < SUBMERSION_FLUID_THRESHOLD)
			return SUBMERSION_NONE
		return prone ? SUBMERSION_FULL : SUBMERSION_PARTIAL
	var/depth = LIQUID_DEPTH(T)
	if(prone && depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		return SUBMERSION_FULL
	if(depth >= SUBMERSION_FLUID_THRESHOLD)
		return depth >= MAX_FLUID_VOLUME ? SUBMERSION_FULL : SUBMERSION_PARTIAL
	return SUBMERSION_NONE

/mob/living/proc/compute_submersion_depth()
	var/turf/T = loc
	if(!isturf(T) || is_floor_hazard_immune())
		return 0
	if((istype(T, /turf/open/water) || isopenspace(T)) && T.holds_up_swimmers())
		return 0
	return T.fluid_depth()

/mob/living/proc/update_submersion()
	var/new_level = compute_submersion_level()
	var/new_depth = compute_submersion_depth()
	if(new_level == submersion_level && new_depth == submersion_depth)
		return
	submersion_level = new_level
	submersion_depth = new_depth
	update_submersion_filter()
	if(new_level >= SUBMERSION_PARTIAL)
		underwater_float_start()
	else
		underwater_float_stop()

/mob/living/proc/is_submerged()
	return submersion_level != SUBMERSION_NONE

/mob/living/proc/underwater_float_start()
	if(underwater_bobbing || (movement_type & (FLOATING|FLYING)))
		return
	underwater_bobbing = TRUE
	underwater_float_animate()

/mob/living/proc/underwater_float_animate()
	animate(src, pixel_z = 2, time = 1.5 SECONDS, loop = -1, flags = ANIMATION_RELATIVE|ANIMATION_PARALLEL)
	animate(pixel_z = -2, time = 1.5 SECONDS, flags = ANIMATION_RELATIVE)

/mob/living/proc/underwater_float_stop()
	if(!underwater_bobbing)
		return
	underwater_bobbing = FALSE
	animate(src, pixel_z = 0, time = 0.5 SECONDS)

/proc/submersion_mask_offset(depth)
	return clamp(SUBMERSION_MASK_OFFSET_WADE + (depth - SUBMERSION_PRONE_FLUID_THRESHOLD) * (SUBMERSION_MASK_OFFSET_FULL - SUBMERSION_MASK_OFFSET_WADE) / (MAX_FLUID_VOLUME - SUBMERSION_PRONE_FLUID_THRESHOLD), SUBMERSION_MASK_OFFSET_WADE, SUBMERSION_MASK_OFFSET_FULL)

/mob/living/proc/update_submersion_filter()
	var/static/icon/mob_cutter = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
	if(submersion_depth <= SUBMERSION_PRONE_FLUID_THRESHOLD)
		clear_waterline()
		remove_filter(SUBMERSION_FILTER_ID)
		return
	var/waterline = submersion_mask_offset(submersion_depth)
	var/matrix/M = transform
	if(!M || (!M.b && !M.d && M.e > 0))
		clear_waterline()
		add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(0, waterline, mob_cutter, null, MASK_INVERSE))
		update_vision_cone()
		return
	remove_filter(SUBMERSION_FILTER_ID)
	if(!waterline_overlay)
		render_target = "*[ref(src)]"
		waterline_overlay = new
		waterline_overlay.render_source = render_target
		vis_contents += waterline_overlay
	waterline_overlay.filters = alpha_mask_filter(0, waterline - pixel_y, mob_cutter, null, MASK_INVERSE)
	update_vision_cone()

/atom/movable/proc/clear_waterline()
	if(!waterline_overlay)
		return
	vis_contents -= waterline_overlay
	QDEL_NULL(waterline_overlay)
	render_target = null

/obj/proc/update_submersion_cut()
	var/static/icon/cutter = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
	var/turf/T = loc
	var/depth = isturf(T) ? T.fluid_depth() : 0
	if(depth <= SUBMERSION_PRONE_FLUID_THRESHOLD)
		clear_submersion_cut()
		return
	if((smoothing_flags & USES_SMOOTHING) || submersion_tiled)
		var/turf/S = get_step(src, SOUTH)
		for(var/obj/O in S)
			if(((O.smoothing_flags & USES_SMOOTHING) || O.submersion_tiled) && (istype(O, type) || istype(src, O.type)))
				clear_submersion_cut()
				return
	var/half = 16
	if(icon)
		var/key = "[icon]"
		half = SSliquid.icon_half_heights[key]
		if(isnull(half))
			var/icon/I = icon(icon)
			half = I.Height() / 2
			SSliquid.icon_half_heights[key] = half
	var/waterline = submersion_mask_offset(depth) + 16 - half - pixel_y
	var/matrix/M = transform
	var/simple = !M || (!M.b && !M.d && M.e > 0)
	if(submersion_cut && submersion_waterline == waterline && submersion_simple == simple)
		return
	submersion_cut = TRUE
	submersion_waterline = waterline
	submersion_simple = simple
	if(simple)
		clear_waterline()
		add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(0, waterline, cutter, null, MASK_INVERSE))
		return
	if(!waterline_overlay)
		if(render_target)
			add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(0, waterline, cutter, null, MASK_INVERSE))
			return
		remove_filter(SUBMERSION_FILTER_ID)
		render_target = "*[ref(src)]"
		waterline_overlay = new
		waterline_overlay.render_source = render_target
		vis_contents += waterline_overlay
	waterline_overlay.filters = alpha_mask_filter(0, waterline, cutter, null, MASK_INVERSE)

/obj/proc/clear_submersion_cut()
	if(!submersion_cut)
		return
	submersion_cut = FALSE
	submersion_waterline = null
	submersion_simple = null
	clear_waterline()
	remove_filter(SUBMERSION_FILTER_ID)

/obj/effect/update_submersion_cut()
	return

/turf/proc/refresh_submersion()
	for(var/mob/living/L in src)
		L.update_submersion()
	for(var/obj/O in src)
		O.update_submersion_cut()

/mob/living/Moved(atom/OldLoc, Dir)
	. = ..()
	update_submersion()

/mob/living/update_mobility()
	. = ..()
	update_submersion()

/mob/living/carbon/update_transform(forcepixel)
	. = ..()
	if(underwater_bobbing)
		underwater_float_animate()
	update_submersion_filter()

/mob/living/simple_animal/update_transform()
	. = ..()
	if(underwater_bobbing)
		underwater_float_animate()
	update_submersion_filter()

/obj/Moved(atom/OldLoc, Dir)
	. = ..()
	var/turf/T = loc
	if(submersion_cut || (isturf(T) && (istype(T, /turf/open/water) || LIQUID_DEPTH(T) > SUBMERSION_PRONE_FLUID_THRESHOLD)))
		update_submersion_cut()

/atom/movable/Destroy(force)
	clear_waterline()
	return ..()
