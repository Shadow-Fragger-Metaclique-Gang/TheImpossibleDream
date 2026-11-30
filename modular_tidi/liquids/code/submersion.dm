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
	var/submersion_size_icon
	var/list/submersion_size

/obj
	var/submersion_half_icon
	var/submersion_half = 16
	var/submersion_tiled = FALSE
	var/submersion_cut = FALSE
	var/obj/effect/submersion_mask/submersion_cut_mask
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

/// Tokens above SUBMERSION_WIDE_MASK are full sprite width, so a standing mob's held items are cut at its own waterline.
/proc/submersion_tile_mask(token)
	var/static/list/masks = list()
	var/icon/mask = masks["[token]"]
	if(mask)
		return mask
	var/wide = token > SUBMERSION_WIDE_MASK
	var/height = clamp(round(wide ? token - SUBMERSION_WIDE_MASK : token), 1, world.icon_size)
	mask = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
	if(wide)
		mask.Crop(1, 1, world.icon_size * 2, world.icon_size)
	else
		mask.Crop(17, 1, 48, 32)
	if(height < world.icon_size)
		mask.Shift(SOUTH, world.icon_size - height)
	masks["[token]"] = mask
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
	if(!isturf(T) || !lying || submersion_exempt || (submersion_boat && submersion_level != SUBMERSION_FULL))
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

/proc/submersion_mask_name(dx, dy)
	return (dx || dy) ? "[SUBMERSION_FILTER_ID]_[dx]_[dy]" : SUBMERSION_FILTER_ID

/turf/proc/submersion_line_for_neighbor()
	if(density)
		return 0
	if((istype(src, /turf/open/water) || isopenspace(src)) && holds_up_swimmers())
		return 0
	var/depth = visual_fluid_depth()
	return depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? submersion_waterline_px(depth) : 0

/// Standing mobs hold things at hand height, so only their own waterline cuts them; lying mobs spread over neighbouring floors, so each wet neighbour cuts its share.
/mob/living/proc/submersion_mask_plan(turf/center, own_depth, settled)
	var/list/plan = list()
	if(!isturf(center) || submersion_exempt || (submersion_boat && submersion_level != SUBMERSION_FULL))
		return plan
	if(own_depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		plan[submersion_mask_name(0, 0)] = list(submersion_waterline_px(own_depth) + (settled && !lying ? SUBMERSION_WIDE_MASK : 0), 0, 0)
	if(!lying)
		return plan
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

/// The cut shape lives on this atom so its transform, which the client interpolates, moves the cut; animating filter values only ever snaps.
/obj/effect/submersion_mask
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vis_flags = VIS_UNDERLAY
	appearance_flags = RESET_TRANSFORM

/proc/submersion_band_icon(wide)
	return submersion_tile_mask(world.icon_size + (wide ? SUBMERSION_WIDE_MASK : 0))

/// Places a full-height band scaled to the waterline, anchored at the tile bottom, at a world-frame offset, then counter-rotates it into the sprite's icon frame.
/proc/submersion_mask_matrix(height, offset_x, offset_y, list/frame)
	var/height_scale = clamp(height, 1, world.icon_size) / world.icon_size
	var/matrix/placed = matrix()
	placed.Scale(1, height_scale)
	placed.Translate(offset_x, offset_y - (world.icon_size / 2) * (1 - height_scale))
	if(frame[1])
		placed.Turn(-frame[1])
	if(frame[2] != 1)
		placed.Scale(1 / frame[2])
	if(frame[3])
		placed.Scale(-1, 1)
	return placed

/// Places the full-width cutter, whose opaque lower half ends at its centre, so that edge sits at the waterline, then counter-rotates it into the object's icon frame.
/proc/submersion_cutter_matrix(waterline, list/frame)
	var/matrix/placed = matrix()
	placed.Translate(0, waterline)
	if(frame[1])
		placed.Turn(-frame[1])
	if(frame[2] != 1)
		placed.Scale(1 / frame[2])
	if(frame[3])
		placed.Scale(-1, 1)
	return placed

/proc/submersion_token_height(token)
	return token > SUBMERSION_WIDE_MASK ? token - SUBMERSION_WIDE_MASK : token

/mob/living/proc/submersion_mask_atom(name, wide)
	var/list/state = submersion_masks?[name]
	var/obj/effect/submersion_mask/mask = state?[5]
	if(!mask)
		mask = new
		mask.render_target = "*[REF(mask)]"
		mask.icon = submersion_band_icon(wide)
		vis_contents += mask
		add_filter(name, 1, alpha_mask_filter(0, 0, null, mask.render_target, MASK_INVERSE))
	else if((state[1] > SUBMERSION_WIDE_MASK) != wide)
		mask.icon = submersion_band_icon(wide)
	return mask

/mob/living/proc/drop_submersion_mask(name)
	var/list/state = submersion_masks?[name]
	remove_filter(name)
	var/obj/effect/submersion_mask/mask = state?[5]
	if(mask)
		vis_contents -= mask
		qdel(mask)
	submersion_masks -= name

/// Keeps a replaced mask drawing for one more tick, because a freshly added mask atom's render target is not ready on the frame it appears.
/mob/living/proc/retire_submersion_mask(name)
	var/list/state = submersion_masks?[name]
	if(!state)
		return
	submersion_masks -= name
	addtimer(CALLBACK(src, PROC_REF(drop_retired_mask), name, state[5]), world.tick_lag)

/mob/living/proc/drop_retired_mask(name, obj/effect/submersion_mask/mask)
	if(submersion_masks?[name])
		return
	remove_filter(name)
	if(mask)
		vis_contents -= mask
		qdel(mask)

/mob/living/proc/clear_submersion_masks()
	for(var/name in submersion_masks.Copy())
		drop_submersion_mask(name)
	submersion_masks = null

/mob/living/proc/update_submersion_filter(level_time = 0)
	submersion_clear_token++
	submersion_slide_end = 0
	if(!length(submersion_masks) && !submersion_wet_nearby())
		return
	var/list/frame = submersion_frame()
	var/list/plan = submersion_mask_plan(loc, submersion_depth, TRUE)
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
	for(var/name in submersion_masks.Copy())
		if(!plan[name])
			if(name == SUBMERSION_SLIDE_MASK)
				retire_submersion_mask(name)
			else
				drop_submersion_mask(name)
			reshaped = TRUE
	for(var/name in plan)
		var/list/want = plan[name]
		var/base_x = origin[1] + want[2] * world.icon_size
		var/base_y = origin[2] + want[3] * world.icon_size
		var/list/have = submersion_masks[name]
		if(have && have[1] == want[1] && have[2] == base_x && have[3] == base_y && have[4] == underwater_bobbing && have[6] == frame[1])
			continue
		var/wide = want[1] > SUBMERSION_WIDE_MASK
		var/height = submersion_token_height(want[1])
		var/easing = level_time && have && (have[1] > SUBMERSION_WIDE_MASK) == wide && have[2] == base_x && have[3] == base_y && have[6] == frame[1]
		var/obj/effect/submersion_mask/mask = submersion_mask_atom(name, wide)
		if(!have)
			reshaped = TRUE
		if(easing)
			animate(mask, transform = submersion_mask_matrix(height, base_x, base_y - bob, frame), time = level_time)
			if(underwater_bobbing)
				addtimer(CALLBACK(src, PROC_REF(resume_submersion_bob), name, submersion_clear_token), level_time)
		else
			mask.transform = submersion_mask_matrix(height, base_x, base_y - bob, frame)
			if(underwater_bobbing)
				animate_submersion_bob(mask, height, base_x, base_y, phase, frame)
		submersion_masks[name] = list(want[1], base_x, base_y, underwater_bobbing && !easing, mask, frame[1])
	if(reshaped)
		update_vision_cone()

/mob/living/proc/resume_submersion_bob(name, token)
	if(token != submersion_clear_token || !underwater_bobbing)
		return
	var/list/have = submersion_masks?[name]
	if(!have)
		return
	var/phase = (world.time - submersion_bob_start) % (SUBMERSION_BOB_HALF * 2)
	animate_submersion_bob(have[5], submersion_token_height(have[1]), have[2], have[3], phase, submersion_frame())
	have[4] = TRUE

/// Counter-bobs the band against the body's pixel_z bob so the waterline stays still while the body rises and falls through it.
/mob/living/proc/animate_submersion_bob(obj/effect/submersion_mask/mask, height, base_x, base_y, phase, list/frame)
	var/matrix/rest = submersion_mask_matrix(height, base_x, base_y, frame)
	var/matrix/crest = submersion_mask_matrix(height, base_x, base_y - SUBMERSION_BOB_HEIGHT, frame)
	var/matrix/start = submersion_mask_matrix(height, base_x, base_y - submersion_bob_offset(phase), frame)
	mask.transform = start
	if(phase < SUBMERSION_BOB_HALF)
		animate(mask, transform = crest, time = SUBMERSION_BOB_HALF - phase, loop = -1)
		animate(transform = rest, time = SUBMERSION_BOB_HALF)
		animate(transform = start, time = phase)
		return
	animate(mask, transform = rest, time = SUBMERSION_BOB_HALF * 2 - phase, loop = -1)
	animate(transform = crest, time = SUBMERSION_BOB_HALF)
	animate(transform = start, time = phase - SUBMERSION_BOB_HALF)

/// Bands stay fixed over their tiles in world space while the sprite glides, so the body passes under the waterline as it enters and out from under it as it leaves.
/mob/living/proc/slide_submersion_mask(turf/from, slide)
	if(!length(submersion_masks) && !submersion_wet_nearby())
		update_submersion_filter()
		return
	var/list/frame = submersion_frame()
	var/old_depth = submersion_depth_at(from)
	submersion_clear_token++
	var/token = submersion_clear_token
	submersion_slide_end = world.time + slide
	var/list/origin = submersion_tile_origin()
	if(!lying && old_depth > SUBMERSION_PRONE_FLUID_THRESHOLD && submersion_depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		var/own = submersion_mask_name(0, 0)
		for(var/name in submersion_masks?.Copy())
			if(name != own)
				drop_submersion_mask(name)
		var/from_token = submersion_waterline_px(old_depth) + SUBMERSION_WIDE_MASK
		var/to_token = submersion_waterline_px(submersion_depth) + SUBMERSION_WIDE_MASK
		var/obj/effect/submersion_mask/wading = submersion_mask_atom(own, TRUE)
		wading.transform = submersion_mask_matrix(submersion_token_height(from_token), origin[1], origin[2], frame)
		animate(wading, transform = submersion_mask_matrix(submersion_token_height(to_token), origin[1], origin[2], frame), time = slide)
		LAZYINITLIST(submersion_masks)
		submersion_masks[own] = list(to_token, origin[1], origin[2], FALSE, wading, frame[1])
		addtimer(CALLBACK(src, PROC_REF(finish_submersion_slide), token), slide)
		return
	var/list/new_plan = submersion_mask_plan(loc, submersion_depth, FALSE)
	var/list/old_plan = submersion_mask_plan(from, old_depth, FALSE)
	if(!length(new_plan) && !length(old_plan))
		update_submersion_filter()
		return
	var/step_x = (x - from.x) * world.icon_size
	var/step_y = (y - from.y) * world.icon_size
	var/list/sliding = list()
	for(var/name in new_plan)
		var/list/want = new_plan[name]
		sliding[name == SUBMERSION_FILTER_ID ? SUBMERSION_SLIDE_MASK : name] = list(want[1], want[2], want[3])
	for(var/name in old_plan)
		var/list/want = old_plan[name]
		var/name_here = submersion_mask_name(want[2] - step_x / world.icon_size, want[3] - step_y / world.icon_size)
		if(name_here == SUBMERSION_FILTER_ID)
			name_here = SUBMERSION_SLIDE_MASK
		if(!sliding[name_here])
			sliding[name_here] = list(want[1], want[2] - step_x / world.icon_size, want[3] - step_y / world.icon_size)
	for(var/name in submersion_masks?.Copy())
		if(!sliding[name])
			drop_submersion_mask(name)
	LAZYINITLIST(submersion_masks)
	for(var/name in sliding)
		var/list/want = sliding[name]
		var/wide = want[1] > SUBMERSION_WIDE_MASK
		var/height = submersion_token_height(want[1])
		var/end_x = origin[1] + want[2] * world.icon_size
		var/end_y = origin[2] + want[3] * world.icon_size
		var/obj/effect/submersion_mask/mask = submersion_mask_atom(name, wide)
		mask.transform = submersion_mask_matrix(height, end_x + step_x, end_y + step_y, frame)
		animate(mask, transform = submersion_mask_matrix(height, end_x, end_y, frame), time = slide)
		submersion_masks[name] = list(want[1], end_x, end_y, FALSE, mask, frame[1])
	update_vision_cone()
	addtimer(CALLBACK(src, PROC_REF(finish_submersion_slide), token), slide)

/mob/living/proc/finish_submersion_slide(token)
	if(token != submersion_clear_token)
		return
	update_submersion_filter()

/mob/living/Destroy()
	if(submersion_masks)
		clear_submersion_masks()
	return ..()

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
	var/matrix/placed = submersion_cutter_matrix(waterline, frame)
	var/easing = level_time && submersion_cut_mask && submersion_simple == frame_key
	submersion_cut = TRUE
	submersion_waterline = waterline
	submersion_simple = frame_key
	if(!submersion_cut_mask)
		submersion_cut_mask = new
		submersion_cut_mask.icon = 'icons/effects/icon_cutter.dmi'
		submersion_cut_mask.icon_state = "icon_cutter"
		submersion_cut_mask.render_target = "*[REF(submersion_cut_mask)]"
		vis_contents += submersion_cut_mask
		add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(0, 0, null, submersion_cut_mask.render_target, MASK_INVERSE))
	if(easing)
		animate(submersion_cut_mask, transform = placed, time = level_time)
	else
		submersion_cut_mask.transform = placed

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
	if(submersion_cut_mask)
		vis_contents -= submersion_cut_mask
		QDEL_NULL(submersion_cut_mask)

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

/obj/Destroy(force)
	if(submersion_cut_mask)
		clear_submersion_cut()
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
