/mob/living
	var/submersion_level = SUBMERSION_NONE
	var/submersion_depth = 0
	var/submersion_clear_token = 0
	var/underwater_bobbing = FALSE
	var/submersion_exempt = NONE
	var/submersion_boat = FALSE
	var/submersion_bob_start = 0
	var/submersion_slide_end = 0
	var/list/submersion_masks
	var/submersion_mask_angle = 0
	var/submersion_size_icon
	var/list/submersion_size

/obj
	var/submersion_half_icon
	var/submersion_half = 16
	var/submersion_tiled = FALSE
	var/submersion_cut = FALSE
	var/submersion_waterline
	var/submersion_simple

/obj/structure/table
	submersion_tiled = TRUE

GLOBAL_LIST_INIT(submersion_neighbor_dirs, list(SOUTH, EAST, WEST, SOUTHEAST, SOUTHWEST))
GLOBAL_LIST_INIT(submersion_signatures, submersion_signature_table())
GLOBAL_LIST_INIT(submersion_watcher_dirs, list(NORTH, WEST, EAST, NORTHWEST, NORTHEAST))

/datum/controller/subsystem/liquid
	var/list/icon_half_heights = list()
	var/list/icon_sizes = list()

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

/turf/proc/visual_fluid_depth()
	if(isopenspace(src))
		var/turf/below = GET_TURF_BELOW(src)
		return below ? below.visual_fluid_depth() : 0
	var/datum/liquid_cell/cell = liquid_cell
	if(!cell)
		return 0
	return cell.vis_depth >= 0 ? cell.vis_depth : cell.depth

/turf/open/water/visual_fluid_depth()
	return fluid_depth()

/turf/open/water/fluid_depth()
	var/tier = water_tier()
	if(tier <= 1)
		return 0
	return tier >= 3 ? MAX_FLUID_VOLUME : 85

/mob/living/proc/compute_submersion_level(turf/T = loc)
	if(!isturf(T) || submersion_exempt)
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

/mob/living/proc/compute_submersion_depth(turf/T = loc)
	if(!isturf(T) || submersion_exempt)
		return 0
	if((istype(T, /turf/open/water) || isopenspace(T)) && T.holds_up_swimmers())
		return 0
	return T.visual_fluid_depth()

/mob/living/proc/submersion_depth_at(turf/T)
	if(submersion_boat && compute_submersion_level(T) != SUBMERSION_FULL)
		return 0
	return compute_submersion_depth(T)

/mob/living/proc/update_submersion(slide = 0, turf/from, level_time = 0)
	var/new_level = compute_submersion_level()
	var/new_depth = compute_submersion_depth()
	if(submersion_boat && new_level != SUBMERSION_FULL)
		new_level = SUBMERSION_NONE
		new_depth = 0
	if(!slide && new_level == submersion_level && SUBMERSION_SIGNATURE(new_depth) == SUBMERSION_SIGNATURE(submersion_depth))
		submersion_depth = new_depth
		return FALSE
	submersion_level = new_level
	submersion_depth = new_depth
	if(new_level >= SUBMERSION_PARTIAL)
		underwater_float_start()
	else
		underwater_float_stop()
	if(slide && isturf(from))
		slide_submersion_mask(from, slide)
	else
		update_submersion_filter(level_time)
	return TRUE

/mob/living/proc/is_submerged()
	return submersion_level != SUBMERSION_NONE

/mob/living/proc/underwater_float_start()
	if(underwater_bobbing || (movement_type & (FLOATING|FLYING)))
		return
	underwater_bobbing = TRUE
	submersion_bob_start = world.time
	underwater_float_animate()

/mob/living/proc/underwater_float_animate()
	animate(src, pixel_z = SUBMERSION_BOB_HEIGHT, time = SUBMERSION_BOB_HALF, loop = -1, flags = ANIMATION_RELATIVE|ANIMATION_PARALLEL)
	animate(pixel_z = -SUBMERSION_BOB_HEIGHT, time = SUBMERSION_BOB_HALF, flags = ANIMATION_RELATIVE)

/mob/living/proc/underwater_float_stop()
	if(!underwater_bobbing)
		return
	underwater_bobbing = FALSE
	animate(src, pixel_z = 0, time = 0.5 SECONDS)

/proc/submersion_mask_offset(depth)
	return clamp(SUBMERSION_MASK_OFFSET_WADE + (depth - SUBMERSION_PRONE_FLUID_THRESHOLD) * (SUBMERSION_MASK_OFFSET_FULL - SUBMERSION_MASK_OFFSET_WADE) / (MAX_FLUID_VOLUME - SUBMERSION_PRONE_FLUID_THRESHOLD), SUBMERSION_MASK_OFFSET_WADE, SUBMERSION_MASK_OFFSET_FULL)

/proc/submersion_waterline_px(depth)
	return round(submersion_mask_offset(depth)) + world.icon_size / 2

/proc/submersion_signature(depth)
	if(depth <= SUBMERSION_PRONE_FLUID_THRESHOLD)
		return 0
	return submersion_waterline_px(depth) + (depth >= SUBMERSION_FLUID_THRESHOLD ? 100 : 0) + (depth >= MAX_FLUID_VOLUME ? 200 : 0)

/proc/submersion_signature_table()
	var/list/table = new /list(SUBMERSION_SIGNATURE_MAX + 1)
	for(var/depth in 0 to SUBMERSION_SIGNATURE_MAX)
		table[depth + 1] = submersion_signature(depth)
	return table

/proc/submersion_level_time(old_depth, new_depth)
	var/old_line = old_depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? submersion_waterline_px(old_depth) : 0
	var/new_line = new_depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? submersion_waterline_px(new_depth) : 0
	return min(abs(new_line - old_line) * SUBMERSION_LEVEL_TIME_PER_PX, SUBMERSION_LEVEL_TIME_MAX)

/proc/submersion_bob_offset(phase)
	if(phase < SUBMERSION_BOB_HALF)
		return phase * SUBMERSION_BOB_HEIGHT / SUBMERSION_BOB_HALF
	return (SUBMERSION_BOB_HALF * 2 - phase) * SUBMERSION_BOB_HEIGHT / SUBMERSION_BOB_HALF

/proc/submersion_tile_mask(height)
	var/static/list/masks = list()
	height = clamp(round(height), 1, world.icon_size)
	var/icon/mask = masks["[height]"]
	if(!mask)
		mask = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
		mask.Crop(17, 1, 48, 32)
		if(height < world.icon_size)
			mask.Shift(SOUTH, world.icon_size - height)
		masks["[height]"] = mask
	return mask

/mob/living/proc/submersion_icon_size()
	if(submersion_size && submersion_size_icon == icon)
		return submersion_size
	var/key = "[icon]"
	var/list/size = SSliquid.icon_sizes[key]
	if(!size)
		size = list(world.icon_size, world.icon_size)
		if(icon)
			var/icon/I = icon(icon)
			size = list(I.Width(), I.Height())
		SSliquid.icon_sizes[key] = size
	submersion_size_icon = icon
	submersion_size = size
	return size

/mob/living/proc/submersion_wet_nearby()
	if(submersion_depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		return TRUE
	var/turf/T = loc
	if(!isturf(T) || submersion_exempt || (submersion_boat && submersion_level != SUBMERSION_FULL))
		return FALSE
	for(var/step_dir in GLOB.submersion_neighbor_dirs)
		var/turf/N = get_step(T, step_dir)
		if(N && (N.liquid_cell || isopenspace(N) || istype(N, /turf/open/water)) && N.submersion_line_for_neighbor())
			return TRUE
	return FALSE

/atom/movable/proc/submersion_frame()
	var/matrix/M = transform
	if(!M || (!M.b && M.e == 1 && M.a == 1))
		return list(0, 1, FALSE)
	var/scale = sqrt(M.b * M.b + M.e * M.e)
	return list(round(90 - arctan(M.b, M.e), SUBMERSION_ANGLE_STEP), scale || 1, M.a * M.e - M.b * M.d < 0)

/proc/submersion_turned_cutter(angle)
	var/static/icon/cutter = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
	var/static/list/turned = list()
	angle = ((round(angle) % 360) + 360) % 360
	if(!angle)
		return cutter
	var/icon/mask = turned["[angle]"]
	if(!mask)
		mask = icon(cutter)
		mask.Turn(-angle)
		turned["[angle]"] = mask
	return mask

/proc/submersion_turned_mask(height, angle)
	var/static/list/turned = list()
	var/icon/base = submersion_tile_mask(height)
	angle = ((round(angle) % 360) + 360) % 360
	if(!angle)
		return base
	var/cache_key = "[height]|[angle]"
	var/icon/mask = turned[cache_key]
	if(!mask)
		mask = icon(base)
		mask.Turn(-angle)
		turned[cache_key] = mask
	return mask

/proc/submersion_to_icon(world_x, world_y, list/frame)
	var/angle = frame[1]
	var/scale = frame[2]
	var/icon_x = (world_x * cos(angle) - world_y * sin(angle)) / scale
	var/icon_y = (world_x * sin(angle) + world_y * cos(angle)) / scale
	return list(frame[3] ? -icon_x : icon_x, icon_y)

/proc/submersion_mask_name(dx, dy)
	return (dx || dy) ? "[SUBMERSION_FILTER_ID]_[dx]_[dy]" : SUBMERSION_FILTER_ID

/turf/proc/submersion_line_for_neighbor()
	if(density)
		return 0
	if((istype(src, /turf/open/water) || isopenspace(src)) && holds_up_swimmers())
		return 0
	var/depth = visual_fluid_depth()
	return depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? submersion_waterline_px(depth) : 0

/mob/living/proc/submersion_mask_plan(turf/center, own_depth)
	var/list/plan = list()
	if(!isturf(center) || submersion_exempt || (submersion_boat && submersion_level != SUBMERSION_FULL))
		return plan
	if(own_depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		plan[submersion_mask_name(0, 0)] = list(submersion_waterline_px(own_depth), 0, 0)
	for(var/step_dir in GLOB.submersion_neighbor_dirs)
		var/turf/N = get_step(center, step_dir)
		var/line = N?.submersion_line_for_neighbor()
		if(!line)
			continue
		var/dx = (step_dir & EAST) ? 1 : ((step_dir & WEST) ? -1 : 0)
		var/dy = (step_dir & NORTH) ? 1 : ((step_dir & SOUTH) ? -1 : 0)
		plan[submersion_mask_name(dx, dy)] = list(line, dx, dy)
	return plan

/mob/living/proc/submersion_tile_origin()
	var/list/size = submersion_icon_size()
	return list(world.icon_size / 2 - size[1] / 2 - pixel_x - pixel_w, world.icon_size / 2 - size[2] / 2 - pixel_y - pixel_z)

/mob/living/proc/clear_submersion_masks()
	for(var/name in submersion_masks)
		remove_filter(name)
	submersion_masks = null

/mob/living/proc/update_submersion_filter(level_time = 0)
	submersion_clear_token++
	submersion_slide_end = 0
	if(!length(submersion_masks) && !submersion_wet_nearby())
		return
	var/list/frame = submersion_frame()
	if(frame[1] != submersion_mask_angle)
		clear_submersion_masks()
		submersion_mask_angle = frame[1]
	var/list/plan = submersion_mask_plan(loc, submersion_depth)
	if(!length(plan))
		if(length(submersion_masks))
			clear_submersion_masks()
			update_vision_cone()
		return
	var/list/origin = submersion_tile_origin()
	var/phase = (world.time - submersion_bob_start) % (SUBMERSION_BOB_HALF * 2)
	var/bob = underwater_bobbing ? submersion_bob_offset(phase) : 0
	LAZYINITLIST(submersion_masks)
	var/reshaped = FALSE
	for(var/index in length(submersion_masks) to 1 step -1)
		var/name = submersion_masks[index]
		if(!plan[name])
			remove_filter(name)
			submersion_masks.Cut(index, index + 1)
			reshaped = TRUE
	for(var/name in plan)
		var/list/want = plan[name]
		var/base_x = origin[1] + want[2] * world.icon_size
		var/base_y = origin[2] + want[3] * world.icon_size
		var/list/have = submersion_masks[name]
		if(have && have[1] == want[1] && have[2] == base_x && have[3] == base_y && have[4] == underwater_bobbing)
			continue
		var/list/at = submersion_to_icon(base_x, base_y - bob, frame)
		var/icon/mask = submersion_turned_mask(want[1], frame[1])
		var/easing = level_time && have && have[1] != want[1] && have[2] == base_x && have[3] == base_y
		if(easing)
			add_filter(name, 1, alpha_mask_filter(at[1], at[2], submersion_turned_mask(have[1], frame[1]), null, MASK_INVERSE))
			animate_submersion_level(get_filter(name), have[1], want[1], level_time, frame[1])
			modify_filter(name, list("icon" = mask), update = FALSE)
			if(underwater_bobbing)
				addtimer(CALLBACK(src, PROC_REF(resume_submersion_bob), name, submersion_clear_token), level_time)
		else
			add_filter(name, 1, alpha_mask_filter(at[1], at[2], mask, null, MASK_INVERSE))
			if(underwater_bobbing)
				animate_submersion_bob(get_filter(name), base_x, base_y, phase, frame)
		if(!have)
			reshaped = TRUE
		submersion_masks[name] = list(want[1], base_x, base_y, underwater_bobbing && !easing)
	if(reshaped)
		update_vision_cone()

/// Steps the band icon one pixel at a time so the top edge climbs or falls while the mask never leaves its tile.
/mob/living/proc/animate_submersion_level(mask, from_height, to_height, time, angle)
	var/step = to_height > from_height ? 1 : -1
	var/step_time = time / abs(to_height - from_height)
	var/height = from_height + step
	animate(mask, icon = submersion_turned_mask(height, angle), time = step_time)
	while(height != to_height)
		height += step
		animate(icon = submersion_turned_mask(height, angle), time = step_time)

/mob/living/proc/resume_submersion_bob(name, token)
	if(token != submersion_clear_token || !underwater_bobbing)
		return
	var/list/have = submersion_masks?[name]
	var/mask = get_filter(name)
	if(!have || !mask)
		return
	var/list/frame = submersion_frame()
	var/phase = (world.time - submersion_bob_start) % (SUBMERSION_BOB_HALF * 2)
	animate_submersion_bob(mask, have[2], have[3], phase, frame)
	have[4] = TRUE

/mob/living/proc/animate_submersion_bob(mask, base_x, base_y, phase, list/frame)
	var/list/rest = submersion_to_icon(base_x, base_y, frame)
	var/list/crest = submersion_to_icon(base_x, base_y - SUBMERSION_BOB_HEIGHT, frame)
	var/list/start = submersion_to_icon(base_x, base_y - submersion_bob_offset(phase), frame)
	if(phase < SUBMERSION_BOB_HALF)
		animate(mask, x = crest[1], y = crest[2], time = SUBMERSION_BOB_HALF - phase, loop = -1)
		animate(x = rest[1], y = rest[2], time = SUBMERSION_BOB_HALF)
		animate(x = start[1], y = start[2], time = phase)
		return
	animate(mask, x = rest[1], y = rest[2], time = SUBMERSION_BOB_HALF * 2 - phase, loop = -1)
	animate(x = crest[1], y = crest[2], time = SUBMERSION_BOB_HALF)
	animate(x = start[1], y = start[2], time = phase - SUBMERSION_BOB_HALF)

/mob/living/proc/slide_submersion_mask(turf/from, slide)
	if(!length(submersion_masks) && !submersion_wet_nearby())
		update_submersion_filter()
		return
	var/list/frame = submersion_frame()
	var/list/new_plan = submersion_mask_plan(loc, submersion_depth)
	var/list/old_plan = submersion_mask_plan(from, submersion_depth_at(from))
	if(!length(new_plan) && !length(old_plan))
		update_submersion_filter()
		return
	submersion_clear_token++
	var/token = submersion_clear_token
	submersion_slide_end = world.time + slide
	if(frame[1] != submersion_mask_angle)
		clear_submersion_masks()
		submersion_mask_angle = frame[1]
	var/list/origin = submersion_tile_origin()
	var/step_x = x - from.x
	var/step_y = y - from.y
	var/list/sliding = list()
	for(var/name in new_plan)
		var/list/want = new_plan[name]
		sliding[name] = list(want[1], want[2], want[3])
	for(var/name in old_plan)
		var/list/want = old_plan[name]
		var/name_here = submersion_mask_name(want[2] - step_x, want[3] - step_y)
		if(!sliding[name_here])
			sliding[name_here] = list(want[1], want[2] - step_x, want[3] - step_y)
	for(var/name in submersion_masks)
		if(!sliding[name])
			remove_filter(name)
	submersion_masks = list()
	for(var/name in sliding)
		var/list/want = sliding[name]
		var/end_x = origin[1] + want[2] * world.icon_size
		var/end_y = origin[2] + want[3] * world.icon_size
		var/list/from_at = submersion_to_icon(end_x + step_x * world.icon_size, end_y + step_y * world.icon_size, frame)
		var/list/to_at = submersion_to_icon(end_x, end_y, frame)
		add_filter(name, 1, alpha_mask_filter(from_at[1], from_at[2], submersion_turned_mask(want[1], frame[1]), null, MASK_INVERSE))
		transition_filter(name, list("x" = to_at[1], "y" = to_at[2]), slide)
		submersion_masks[name] = list(want[1], end_x, end_y, FALSE)
	update_vision_cone()
	addtimer(CALLBACK(src, PROC_REF(finish_submersion_slide), token), slide)

/mob/living/proc/finish_submersion_slide(token)
	if(token != submersion_clear_token)
		return
	update_submersion_filter()

/obj/proc/update_submersion_cut(level_time = 0)
	var/turf/T = loc
	var/depth = isturf(T) ? T.visual_fluid_depth() : 0
	if(depth <= SUBMERSION_PRONE_FLUID_THRESHOLD)
		clear_submersion_cut()
		return
	if(submersion_continues_south())
		clear_submersion_cut()
		return
	if(submersion_half_icon != icon)
		submersion_half_icon = icon
		submersion_half = 16
		if(icon)
			var/key = "[icon]"
			submersion_half = SSliquid.icon_half_heights[key]
			if(isnull(submersion_half))
				var/icon/I = icon(icon)
				submersion_half = I.Height() / 2
				SSliquid.icon_half_heights[key] = submersion_half
	var/half = submersion_half
	var/waterline = submersion_waterline_px(depth) - half - pixel_y
	var/list/frame = submersion_frame()
	var/frame_key = frame[1] * 2 + (frame[3] ? 1 : 0)
	if(submersion_cut && submersion_waterline == waterline && submersion_simple == frame_key)
		return
	var/list/at = submersion_to_icon(0, waterline, frame)
	if(level_time && submersion_cut && submersion_simple == frame_key && !isnull(get_filter(SUBMERSION_FILTER_ID)))
		submersion_waterline = waterline
		transition_filter(SUBMERSION_FILTER_ID, list("x" = at[1], "y" = at[2]), level_time)
		return
	submersion_cut = TRUE
	submersion_waterline = waterline
	submersion_simple = frame_key
	add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(at[1], at[2], submersion_turned_cutter(frame[1]), null, MASK_INVERSE))

/obj/proc/submersion_continues_south()
	var/run_vertical = (flags_1 & ON_BORDER_1) && (dir == EAST || dir == WEST)
	if(!run_vertical && !(smoothing_flags & USES_SMOOTHING) && !submersion_tiled)
		return FALSE
	var/turf/S = get_step(src, SOUTH)
	for(var/obj/O in S)
		if(!istype(O, type) && !istype(src, O.type))
			continue
		if(run_vertical ? O.dir == dir : ((O.smoothing_flags & USES_SMOOTHING) || O.submersion_tiled))
			return TRUE
	return FALSE

/obj/proc/clear_submersion_cut()
	if(!submersion_cut)
		return
	submersion_cut = FALSE
	submersion_waterline = null
	submersion_simple = null
	remove_filter(SUBMERSION_FILTER_ID)

/obj/effect/update_submersion_cut(level_time = 0)
	return

/obj/projectile/update_submersion_cut(level_time = 0)
	return

/obj/structure/stairs/update_submersion_cut(level_time = 0)
	clear_submersion_cut()
	var/turf/T = loc
	layer = isturf(T) && T.fluid_depth() > SUBMERSION_PRONE_FLUID_THRESHOLD ? WATER_OVERLAY_LAYER - 0.01 : initial(layer)

/turf/proc/refresh_submersion(level_time = 0)
	for(var/mob/living/L in src)
		L.update_submersion(level_time = level_time)
	for(var/obj/O in src)
		O.update_submersion_cut(level_time)
	for(var/step_dir in GLOB.submersion_watcher_dirs)
		var/turf/N = get_step(src, step_dir)
		for(var/mob/living/L in N)
			L.update_submersion_filter(level_time)

/mob/living/Moved(atom/OldLoc, Dir)
	. = ..()
	if(glide_size > 0 && isturf(OldLoc) && isturf(loc) && OldLoc.z == z && get_dist(OldLoc, loc) == 1)
		update_submersion(round(world.icon_size / glide_size * world.tick_lag, world.tick_lag), OldLoc)
		return
	update_submersion()

/atom/movable/proc/refresh_own_submersion()
	return

/mob/living/refresh_own_submersion()
	update_submersion()

/mob/living/proc/set_submersion_exempt(flag, on)
	var/was = submersion_exempt
	if(on)
		submersion_exempt |= flag
	else
		submersion_exempt &= ~flag
	if(!was != !submersion_exempt)
		update_submersion()

/mob/living/proc/on_submersion_throw(datum/source, datum/thrownthing/thrown, spin)
	SIGNAL_HANDLER
	set_submersion_exempt(SUBMERSION_EXEMPT_THROWN, TRUE)

/mob/living/proc/on_submersion_species(datum/source, datum/species/new_species, datum/species/old_species)
	SIGNAL_HANDLER
	set_submersion_exempt(SUBMERSION_EXEMPT_SPECIES, new_species?.is_floor_hazard_immune(src))

/obj/vehicle/Initialize(mapload)
	. = ..()
	RegisterSignal(src, COMSIG_MOVABLE_BUCKLE, PROC_REF(on_submersion_buckle))
	RegisterSignal(src, COMSIG_MOVABLE_UNBUCKLE, PROC_REF(on_submersion_unbuckle))

/obj/vehicle/proc/on_submersion_buckle(datum/source, mob/living/rider, force)
	SIGNAL_HANDLER
	if(isliving(rider))
		rider.submersion_boat = TRUE
		rider.update_submersion()

/obj/vehicle/proc/on_submersion_unbuckle(datum/source, mob/living/rider, force)
	SIGNAL_HANDLER
	if(isliving(rider))
		rider.submersion_boat = FALSE
		rider.update_submersion()

/obj/refresh_own_submersion()
	if(isturf(loc) || submersion_cut)
		update_submersion_cut()

/datum/thrownthing/finalize(hit = FALSE, target = null)
	var/atom/movable/landed = thrownthing
	. = ..()
	if(QDELETED(landed))
		return
	if(isliving(landed))
		var/mob/living/L = landed
		L.submersion_exempt &= ~SUBMERSION_EXEMPT_THROWN
	landed.refresh_own_submersion()

/atom/movable/setMovetype(newval)
	. = ..()
	refresh_own_submersion()

/mob/living/setMovetype(newval)
	if(newval & (FLYING|FLOATING))
		submersion_exempt |= SUBMERSION_EXEMPT_FLIGHT
	else
		submersion_exempt &= ~SUBMERSION_EXEMPT_FLIGHT
	return ..()

/mob/living/Initialize(mapload)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL)
		if(movement_type & (FLYING|FLOATING))
			submersion_exempt |= SUBMERSION_EXEMPT_FLIGHT
		var/mob/living/carbon/human/H = src
		if(ishuman(H) && H.dna?.species?.is_floor_hazard_immune(H))
			submersion_exempt |= SUBMERSION_EXEMPT_SPECIES
		RegisterSignal(src, COMSIG_MOVABLE_POST_THROW, PROC_REF(on_submersion_throw))
		RegisterSignal(src, COMSIG_SPECIES_GAIN, PROC_REF(on_submersion_species))
		update_submersion()

/obj/Initialize(mapload)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL && isturf(loc))
		update_submersion_cut()

/obj/set_is_platform(new_platform_status)
	. = ..()
	var/turf/T = get_turf(src)
	T?.refresh_submersion()

/mob/living/check_drowning()
	var/turf/T = loc
	if(submersion_level || submersion_depth || (isturf(T) && (T.liquid_cell || istype(T, /turf/open/water) || isopenspace(T))))
		update_submersion()
	return ..()

/mob/living/update_mobility()
	. = ..()
	update_submersion()

/mob/living/carbon/update_transform(forcepixel)
	. = ..()
	refresh_waterline()

/mob/living/simple_animal/update_transform()
	. = ..()
	refresh_waterline()

/obj/Moved(atom/OldLoc, Dir)
	. = ..()
	var/turf/T = loc
	if(submersion_cut || (isturf(T) && (istype(T, /turf/open/water) || LIQUID_DEPTH(T) > SUBMERSION_PRONE_FLUID_THRESHOLD)))
		update_submersion_cut()

/atom/movable/Destroy(force)
	return ..()

/mob/living/simple_animal/update_mobility(value_otherwise = TRUE)
	. = ..()
	update_submersion()

/mob/proc/refresh_waterline()
	return

/mob/living/refresh_waterline()
	if(world.time < submersion_slide_end)
		return
	update_submersion_filter()

/mob/pixel_shift(direction)
	. = ..()
	refresh_waterline()

/mob/unpixel_shift()
	. = ..()
	refresh_waterline()

/mob/pixel_rotate(angle)
	. = ..()
	refresh_waterline()

/mob/living/reset_pixel_rotation()
	. = ..()
	refresh_waterline()

/mob/dropItemToGround(obj/item/I, force = FALSE, silent = TRUE)
	. = ..()
	if(I && isturf(I.loc))
		I.update_submersion_cut()

/obj/item/Initialize(mapload)
	. = ..()
	if(. != INITIALIZE_HINT_QDEL && isturf(loc))
		update_submersion_cut()
