/obj
	var/occludes = FALSE
	var/occlusion_sides = NONE
	var/occlusion_watchers = 0
	var/turf/occlusion_turf
	var/occlusion_name

/obj/structure/fluff/railing
	occludes = TRUE

/turf
	var/occlusion_near = 0
	var/list/occluders

/mob/living
	var/list/occlusion_masks
	var/occlusion_token = 0

GLOBAL_VAR_INIT(occlusion_edits, 0)
GLOBAL_LIST_INIT(occlusion_watch_dirs, list(SOUTH, SOUTHEAST, SOUTHWEST, EAST, WEST))
GLOBAL_LIST_INIT(occlusion_front_watchers, list(NORTH, NORTHEAST, NORTHWEST))
GLOBAL_LIST_INIT(occlusion_side_watchers, list(EAST, WEST))

/// Which watcher rows this occluder sits in front of, decided once from how it actually draws so movement never re-derives it.
/obj/proc/compute_occlusion_sides()
	occlusion_sides = NONE
	if(!occludes || plane > GAME_PLANE || layer >= MOB_LAYER)
		return
	occlusion_sides |= OCCLUSION_FRONT_ROW
	if(dir == EAST || dir == WEST || istype(src, /obj/structure/fluff/railing/fence))
		occlusion_sides |= OCCLUSION_SIDE_ROW

/obj/proc/register_occlusion()
	var/turf/T = loc
	if(!isturf(T) || !occlusion_sides)
		return
	occlusion_turf = T
	occlusion_name = "occlusion_[REF(src)]"
	LAZYADD(T.occluders, src)
	adjust_occlusion_watchers(T, 1)

/obj/proc/unregister_occlusion()
	var/turf/T = occlusion_turf
	if(!T)
		return
	occlusion_turf = null
	LAZYREMOVE(T.occluders, src)
	adjust_occlusion_watchers(T, -1)

/obj/proc/adjust_occlusion_watchers(turf/T, amount)
	GLOB.occlusion_edits++
	if(occlusion_sides & OCCLUSION_FRONT_ROW)
		for(var/step_dir in GLOB.occlusion_front_watchers)
			var/turf/W = get_step(T, step_dir)
			if(W)
				W.occlusion_near += amount
				W.refresh_occlusion_watchers()
	if(occlusion_sides & OCCLUSION_SIDE_ROW)
		for(var/step_dir in GLOB.occlusion_side_watchers)
			var/turf/W = get_step(T, step_dir)
			if(W)
				W.occlusion_near += amount
				W.refresh_occlusion_watchers()

/turf/proc/refresh_occlusion_watchers()
	for(var/mob/living/L in src)
		L.refresh_occlusion()

/// ChangeTurf builds a fresh turf, so the occlusion state has to be carried onto it.
/turf/ChangeTurf(path, list/new_baseturfs, flags)
	var/old_near = occlusion_near
	var/list/old_occluders = occluders
	var/old_edits = GLOB.occlusion_edits
	. = ..()
	var/turf/changed = .
	if(!changed)
		return
	if(old_edits != GLOB.occlusion_edits)
		changed.rebuild_occlusion()
		return
	if(old_occluders)
		changed.occluders = old_occluders
	if(changed.occlusion_near != old_near)
		changed.occlusion_near = old_near
		changed.refresh_occlusion_watchers()

/// Recounts from the occluders standing here and around, because edits made while the turf was being replaced may have landed on either turf.
/turf/proc/rebuild_occlusion()
	occluders = null
	for(var/obj/O in src)
		if(O.occlusion_turf == src)
			LAZYADD(occluders, O)
	occlusion_near = 0
	for(var/step_dir in GLOB.occlusion_watch_dirs)
		var/turf/N = get_step(src, step_dir)
		if(!N)
			continue
		var/side = (step_dir & SOUTH) ? OCCLUSION_FRONT_ROW : OCCLUSION_SIDE_ROW
		for(var/obj/O in N)
			if(O.occlusion_turf == N && (O.occlusion_sides & side))
				occlusion_near++
	refresh_occlusion_watchers()
	if(!occluders)
		return
	for(var/step_dir in GLOB.occlusion_front_watchers + GLOB.occlusion_side_watchers)
		var/turf/W = get_step(src, step_dir)
		W?.refresh_occlusion_watchers()

/obj/proc/watch_occlusion()
	if(!occlusion_watchers++)
		render_target = occlusion_name

/obj/proc/unwatch_occlusion()
	if(occlusion_watchers > 0 && !--occlusion_watchers)
		render_target = null

/obj/structure/fluff/railing/Initialize(mapload)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		compute_occlusion_sides()
		register_occlusion()

/obj/Destroy(force)
	if(occlusion_turf)
		unregister_occlusion()
	return ..()

/obj/Moved(atom/OldLoc, Dir)
	. = ..()
	if(occlusion_turf)
		unregister_occlusion()
		register_occlusion()

/obj/structure/fluff/railing/setDir(newdir)
	. = ..()
	if(occludes)
		unregister_occlusion()
		compute_occlusion_sides()
		register_occlusion()

/// Draws an occluder's live render as its own appearance so the mask can be slid by transform, which the client interpolates.
/obj/effect/occlusion_mask
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vis_flags = VIS_UNDERLAY
	appearance_flags = RESET_TRANSFORM

/mob/living/proc/add_occlusion_mask(obj/O)
	var/obj/effect/occlusion_mask/mask = new
	O.watch_occlusion()
	mask.render_source = O.occlusion_name
	mask.render_target = "*[REF(mask)]"
	vis_contents += mask
	add_filter(O.occlusion_name, OCCLUSION_FILTER_PRIORITY, alpha_mask_filter(0, 0, null, mask.render_target, MASK_INVERSE))
	return mask

/mob/living/proc/drop_occlusion_mask(obj/O)
	var/list/state = occlusion_masks?[O]
	remove_filter(O.occlusion_name)
	var/obj/effect/occlusion_mask/mask = state?[3]
	if(mask)
		vis_contents -= mask
		qdel(mask)
	O.unwatch_occlusion()
	LAZYREMOVE(occlusion_masks, O)

/mob/living/proc/clear_occlusion_masks()
	for(var/obj/O as anything in occlusion_masks?.Copy())
		drop_occlusion_mask(O)
	occlusion_masks = null

/// Masks this mob's overhang wherever a neighbouring occluder that should be in front of it is drawing, using that occluder's own live render.
/mob/living/proc/refresh_occlusion(slide = 0, turf/from)
	occlusion_token++
	var/turf/T = loc
	if(!isturf(T) || !T.occlusion_near)
		if(occlusion_masks)
			clear_occlusion_masks()
		return
	var/matrix/M = transform
	if(M.b || M.d)
		if(occlusion_masks)
			clear_occlusion_masks()
		return
	var/own_x = pixel_x + pixel_w
	var/own_y = pixel_y + pixel_z
	var/list/wanted
	for(var/step_dir in GLOB.occlusion_watch_dirs)
		var/turf/N = get_step(T, step_dir)
		if(!N?.occluders)
			continue
		var/side = (step_dir & SOUTH) ? OCCLUSION_FRONT_ROW : OCCLUSION_SIDE_ROW
		var/base_x = ((step_dir & EAST) ? world.icon_size : ((step_dir & WEST) ? -world.icon_size : 0)) - own_x
		var/base_y = ((step_dir & SOUTH) ? -world.icon_size : 0) - own_y
		for(var/obj/O as anything in N.occluders)
			if(O.occlusion_sides & side)
				LAZYSET(wanted, O, list(base_x + O.pixel_x + O.pixel_w, base_y + O.pixel_y + O.pixel_z))
	var/step_x = 0
	var/step_y = 0
	if(slide && isturf(from))
		step_x = (x - from.x) * world.icon_size
		step_y = (y - from.y) * world.icon_size
	var/list/leaving
	for(var/obj/O as anything in occlusion_masks?.Copy())
		if(wanted?[O])
			continue
		if(!slide)
			drop_occlusion_mask(O)
			continue
		var/list/was = occlusion_masks[O]
		var/obj/effect/occlusion_mask/mask = was[3]
		animate(mask, transform = matrix(1, 0, was[1] - step_x, 0, 1, was[2] - step_y), time = slide)
		LAZYADD(leaving, O)
	for(var/obj/O as anything in wanted)
		var/list/at = wanted[O]
		var/list/was = occlusion_masks?[O]
		var/obj/effect/occlusion_mask/mask = was ? was[3] : add_occlusion_mask(O)
		if(slide)
			mask.transform = matrix(1, 0, at[1] + step_x, 0, 1, at[2] + step_y)
			animate(mask, transform = matrix(1, 0, at[1], 0, 1, at[2]), time = slide)
		else if(!was || was[1] != at[1] || was[2] != at[2])
			mask.transform = matrix(1, 0, at[1], 0, 1, at[2])
		LAZYSET(occlusion_masks, O, list(at[1], at[2], mask))
	if(leaving)
		addtimer(CALLBACK(src, PROC_REF(drop_leaving_occlusion), leaving, occlusion_token), slide)

/mob/living/proc/drop_leaving_occlusion(list/leaving, token)
	if(token != occlusion_token)
		return
	for(var/obj/O as anything in leaving)
		drop_occlusion_mask(O)

/mob/living/Initialize(mapload)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		var/turf/T = loc
		if(isturf(T) && T.occlusion_near)
			refresh_occlusion()

/mob/living/Moved(atom/OldLoc, Dir)
	. = ..()
	var/turf/T = loc
	if(!occlusion_masks && !(isturf(T) && T.occlusion_near))
		return
	if(glide_size > 0 && isturf(OldLoc) && isturf(T) && OldLoc.z == z && get_dist(OldLoc, T) == 1)
		refresh_occlusion(round(world.icon_size / glide_size * world.tick_lag, world.tick_lag), OldLoc)
		return
	refresh_occlusion()

/mob/living/carbon/update_transform(forcepixel)
	. = ..()
	if(occlusion_masks || (isturf(loc) && loc:occlusion_near))
		refresh_occlusion()

/mob/living/simple_animal/update_transform()
	. = ..()
	if(occlusion_masks || (isturf(loc) && loc:occlusion_near))
		refresh_occlusion()

/mob/living/pixel_shift(direction)
	. = ..()
	if(occlusion_masks || (isturf(loc) && loc:occlusion_near))
		refresh_occlusion()

/mob/living/unpixel_shift()
	. = ..()
	if(occlusion_masks || (isturf(loc) && loc:occlusion_near))
		refresh_occlusion()

/mob/living/Destroy()
	if(occlusion_masks)
		clear_occlusion_masks()
	return ..()
