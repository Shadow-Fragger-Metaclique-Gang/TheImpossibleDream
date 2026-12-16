/mob/living
	var/submersion_level = SUBMERSION_NONE
	var/submersion_depth = 0
	var/submersion_clear_token = 0
	var/underwater_bobbing = FALSE
	var/submersion_exempt = NONE
	var/submersion_boat = FALSE
	var/submersion_bob_start = 0
	var/submersion_slide_end = 0
	var/obj/effect/submersion_mask/submersion_mask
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

/// The tiles a lying body can reach, with how far each sits from the body's own cell.
GLOBAL_LIST_INIT(submersion_neighbor_dirs, submersion_neighbor_cells())
GLOBAL_LIST_INIT(submersion_signatures, submersion_signature_table())
GLOBAL_LIST_INIT(submersion_waterlines, submersion_waterline_table())
GLOBAL_LIST_INIT(submersion_watcher_dirs, list(NORTH, WEST, EAST, NORTHWEST, NORTHEAST))

/datum/controller/subsystem/liquid
	var/list/icon_half_heights = list()
	var/list/icon_sizes = list()

/turf/proc/fluid_depth()
	if(isopenspace(src))
		var/turf/bed = liquid_bed_below()
		return bed ? bed.fluid_depth() : 0
	return LIQUID_DEPTH(src)

/turf/proc/visual_fluid_depth()
	if(isopenspace(src))
		var/turf/bed = liquid_bed_below()
		return bed ? bed.visual_fluid_depth() : 0
	var/datum/liquid_cell/cell = liquid_cell
	if(!cell)
		return 0
	return cell.vis_depth >= 0 ? cell.vis_depth : cell.depth

/turf/open/water/visual_fluid_depth()
	return WATER_TIER_FLUID_DEPTH(drawn_tier)

/turf/open/water/fluid_depth()
	return WATER_TIER_FLUID_DEPTH(drawn_tier)

/mob/living/proc/compute_submersion_level(turf/T = loc)
	if(!isturf(T) || submersion_exempt || PLATFORM_OVER_LIQUID(T))
		return SUBMERSION_NONE
	var/prone = !(mobility_flags & MOBILITY_STAND)
	if(istype(T, /turf/open/water))
		if(T.water_tier() <= 1)
			return SUBMERSION_NONE
		return prone ? SUBMERSION_FULL : SUBMERSION_PARTIAL
	if(isopenspace(T))
		if(T.fluid_depth() < SUBMERSION_FLUID_THRESHOLD)
			return SUBMERSION_NONE
		return prone ? SUBMERSION_FULL : SUBMERSION_PARTIAL
	var/depth = LIQUID_DEPTH(T)
	if(prone && depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		return SUBMERSION_FULL
	if(depth >= SUBMERSION_FLUID_THRESHOLD)
		return depth >= MAX_FLUID_VOLUME ? SUBMERSION_FULL : SUBMERSION_PARTIAL
	return SUBMERSION_NONE

/mob/living/proc/compute_submersion_depth(turf/T = loc)
	if(!isturf(T) || submersion_exempt || PLATFORM_OVER_LIQUID(T))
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

/proc/submersion_waterline_table()
	var/list/table = new /list(SUBMERSION_SIGNATURE_MAX + 1)
	for(var/depth in 0 to SUBMERSION_SIGNATURE_MAX)
		table[depth + 1] = submersion_waterline_px(depth)
	return table

/proc/submersion_signature(depth)
	if(depth <= SUBMERSION_PRONE_FLUID_THRESHOLD)
		return 0
	return submersion_waterline_px(depth) + (depth >= SUBMERSION_FLUID_THRESHOLD ? 100 : 0) + (depth >= MAX_FLUID_VOLUME ? 200 : 0)

/proc/submersion_neighbor_cells()
	var/list/cells = new /list(SOUTHWEST)
	for(var/step_dir in list(SOUTH, EAST, WEST, SOUTHEAST, SOUTHWEST))
		cells[step_dir] = 0
	return cells

/proc/submersion_signature_table()
	var/list/table = new /list(SUBMERSION_SIGNATURE_MAX + 1)
	for(var/depth in 0 to SUBMERSION_SIGNATURE_MAX)
		table[depth + 1] = submersion_signature(depth)
	return table

/proc/submersion_level_time(old_depth, new_depth)
	var/old_line = old_depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? SUBMERSION_WATERLINE(old_depth) : 0
	var/new_line = new_depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? SUBMERSION_WATERLINE(new_depth) : 0
	return min(abs(new_line - old_line) * SUBMERSION_LEVEL_TIME_PER_PX, SUBMERSION_LEVEL_TIME_MAX)

/proc/submersion_bob_offset(phase)
	if(phase < SUBMERSION_BOB_HALF)
		return phase * SUBMERSION_BOB_HEIGHT / SUBMERSION_BOB_HALF
	return (SUBMERSION_BOB_HALF * 2 - phase) * SUBMERSION_BOB_HEIGHT / SUBMERSION_BOB_HALF

/// One tile's column of the cutter lowered to the waterline, so it never reaches past its own tile and the fade keeps its drawn size.
/proc/submersion_tile_mask(height)
	var/static/list/masks = new /list(world.icon_size)
	var/icon/mask = masks[height]
	if(mask)
		return mask
	mask = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
	mask.Crop(17, 1, 48, 32)
	if(height < world.icon_size)
		mask.Shift(SOUTH, world.icon_size - height)
	masks[height] = mask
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

/turf/proc/submersion_line_for_neighbor()
	if(density || PLATFORM_OVER_LIQUID(src))
		return 0
	var/depth = visual_fluid_depth()
	return depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? SUBMERSION_WATERLINE(depth) : 0

/// Standing mobs hold things at hand height, so only their own waterline cuts them; lying mobs spread over neighbouring floors, so each wet neighbour cuts its share. Cells already filled keep their line.
/mob/living/proc/fill_submersion_cells(list/cells, turf/center, own_depth, shift_x, shift_y)
	if(!isturf(center) || submersion_exempt || (submersion_boat && submersion_level != SUBMERSION_FULL))
		return
	var/home = SUBMERSION_CELL(shift_x, shift_y)
	if(own_depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		cells[home] ||= SUBMERSION_WATERLINE(own_depth)
	if(!lying)
		return
	for(var/step_dir in GLOB.submersion_neighbor_dirs)
		var/turf/N = get_step(center, step_dir)
		if(!N || (!N.liquid_cell && !isopenspace(N)))
			continue
		var/cell = home + GLOB.submersion_neighbor_dirs[step_dir]
		cells[cell] ||= N.submersion_line_for_neighbor()

/mob/living/proc/submersion_tile_origin()
	var/list/size = submersion_icon_size()
	return list(world.icon_size / 2 - size[1] / 2 - pixel_x - pixel_w, world.icon_size / 2 - size[2] / 2 - pixel_y - pixel_z)

/// The cut shape lives on this atom so its transform, which the client interpolates, moves the cut; animating filter values only ever snaps. A mob keeps its one mask for life, because making and deleting them cost more than everything else about wading.
/obj/effect/submersion_mask
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vis_flags = VIS_UNDERLAY
	appearance_flags = RESET_TRANSFORM | KEEP_TOGETHER
	icon = 'icons/effects/icon_cutter.dmi'
	icon_state = "icon_cutter"
	/// Null while the mask is the whole cutter, otherwise the key of the tile bands drawn on it.
	var/bands
	var/shown = FALSE
	var/height = 0
	var/base_x = 0
	var/base_y = 0
	var/angle = 0
	var/bobbing = FALSE

/// Draws a set of tile bands as a few overlays: equal neighbours in a row become one wide band, and a tile under an equally deep one is filled solid, since the water does not end between them.
/proc/submersion_band_overlays(key, list/cells)
	var/static/list/cache = list()
	var/static/icon/solid
	. = cache[key]
	if(.)
		return
	if(!solid)
		solid = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
		solid.Crop(17, 1, 48, world.icon_size / 2)
	var/list/drawn = list()
	for(var/row in 0 to SUBMERSION_CELL_ROWS - 1)
		var/column = 1
		while(column <= SUBMERSION_CELL_COLUMNS)
			var/cell = row * SUBMERSION_CELL_COLUMNS + column
			var/line = cells[cell]
			if(!line)
				column++
				continue
			var/joined = row < SUBMERSION_CELL_ROWS - 1 && cells[cell + SUBMERSION_CELL_COLUMNS] == line
			var/last = column
			while(last < SUBMERSION_CELL_COLUMNS)
				var/next_cell = row * SUBMERSION_CELL_COLUMNS + last + 1
				if(cells[next_cell] != line || joined != (row < SUBMERSION_CELL_ROWS - 1 && cells[next_cell + SUBMERSION_CELL_COLUMNS] == line))
					break
				last++
			var/mutable_appearance/band = new()
			band.icon = joined ? solid : submersion_tile_mask(line)
			var/offset_x = ((column + last) / 2 - SUBMERSION_CELL_HOME_COLUMN) * world.icon_size
			var/offset_y = (row + 1 - SUBMERSION_CELL_HOME_ROW) * world.icon_size
			if(joined)
				offset_y += world.icon_size / 4
			band.transform = matrix(last - column + 1, 0, offset_x, 0, joined ? 2 : 1, offset_y)
			drawn += band
			column = last + 1
	if(length(cache) >= SUBMERSION_SHAPE_CACHE_MAX)
		cache.Cut()
	cache[key] = drawn
	return drawn

/// Places a mask at a world-frame offset, then counter-rotates it into the sprite's icon frame. The whole cutter is lowered to the waterline; tile bands are already drawn at theirs.
/proc/submersion_mask_matrix(rise, offset_x, offset_y, list/frame)
	var/matrix/placed = matrix(1, 0, offset_x, 0, 1, offset_y + rise)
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

/// Puts the mob's one mask on screen with the wanted shape.
/mob/living/proc/show_submersion_mask(bands, list/cells)
	var/static/icon/blank
	var/obj/effect/submersion_mask/mask = submersion_mask
	if(!mask)
		mask = new
		mask.render_target = "*[REF(mask)]"
		submersion_mask = mask
	if(mask.bands != bands)
		if(bands)
			if(!mask.bands)
				if(!blank)
					blank = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
					blank.Crop(17, world.icon_size + 1, 48, world.icon_size * 2)
				mask.icon = blank
			mask.overlays = submersion_band_overlays(bands, cells)
		else
			mask.icon = initial(mask.icon)
			mask.overlays = null
		mask.bands = bands
	if(!mask.shown)
		mask.shown = TRUE
		vis_contents += mask
		add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(0, 0, null, mask.render_target, MASK_INVERSE))
		update_vision_cone()
	return mask

/mob/living/proc/hide_submersion_mask()
	if(!submersion_mask?.shown)
		return
	submersion_mask.shown = FALSE
	remove_filter(SUBMERSION_FILTER_ID)
	vis_contents -= submersion_mask
	update_vision_cone()

/mob/living/proc/update_submersion_filter(level_time = 0)
	submersion_clear_token++
	submersion_slide_end = 0
	var/obj/effect/submersion_mask/mask = submersion_mask
	if(!mask?.shown && !submersion_wet_nearby())
		return
	var/height = 0
	var/bands
	var/list/cells
	if(lying)
		cells = new /list(SUBMERSION_CELL_COUNT)
		fill_submersion_cells(cells, loc, submersion_depth, 0, 0)
		height = cells[SUBMERSION_CELL(0, 0)]
		bands = cells.Join(",")
		if(bands == SUBMERSION_DRY_KEY)
			hide_submersion_mask()
			return
	else if(submersion_depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		height = SUBMERSION_WATERLINE(submersion_depth)
	else
		hide_submersion_mask()
		return
	var/list/frame = submersion_frame()
	var/list/origin = submersion_tile_origin()
	var/base_x = origin[1]
	var/base_y = origin[2]
	var/same_place = mask?.shown && mask.base_x == base_x && mask.base_y == base_y && mask.angle == frame[1]
	if(same_place && mask.bands == bands && mask.height == height && mask.bobbing == underwater_bobbing)
		return
	var/easing = level_time && same_place && !mask.bands == !bands
	var/old_height = mask?.height
	mask = show_submersion_mask(bands, cells)
	var/phase = (world.time - submersion_bob_start) % (SUBMERSION_BOB_HALF * 2)
	var/bob = underwater_bobbing ? submersion_bob_offset(phase) : 0
	var/rise = bands ? 0 : height - world.icon_size / 2
	if(easing)
		if(bands)
			mask.transform = submersion_mask_matrix(old_height - height, base_x, base_y - bob, frame)
		animate(mask, transform = submersion_mask_matrix(rise, base_x, base_y - bob, frame), time = level_time)
		if(underwater_bobbing)
			addtimer(CALLBACK(src, PROC_REF(resume_submersion_bob), submersion_clear_token), level_time)
	else if(underwater_bobbing)
		animate_submersion_bob(mask, rise, base_x, base_y, phase, frame)
	else
		mask.transform = submersion_mask_matrix(rise, base_x, base_y, frame)
	mask.height = height
	mask.base_x = base_x
	mask.base_y = base_y
	mask.angle = frame[1]
	mask.bobbing = underwater_bobbing && !easing

/mob/living/proc/resume_submersion_bob(token)
	var/obj/effect/submersion_mask/mask = submersion_mask
	if(token != submersion_clear_token || !underwater_bobbing || !mask?.shown)
		return
	var/phase = (world.time - submersion_bob_start) % (SUBMERSION_BOB_HALF * 2)
	animate_submersion_bob(mask, mask.bands ? 0 : mask.height - world.icon_size / 2, mask.base_x, mask.base_y, phase, submersion_frame())
	mask.bobbing = TRUE

/// Counter-bobs the mask against the body's pixel_z bob so the waterline stays still while the body rises and falls through it.
/mob/living/proc/animate_submersion_bob(obj/effect/submersion_mask/mask, rise, base_x, base_y, phase, list/frame)
	var/matrix/rest = submersion_mask_matrix(rise, base_x, base_y, frame)
	var/matrix/crest = submersion_mask_matrix(rise, base_x, base_y - SUBMERSION_BOB_HEIGHT, frame)
	var/matrix/start = submersion_mask_matrix(rise, base_x, base_y - submersion_bob_offset(phase), frame)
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
	var/obj/effect/submersion_mask/mask = submersion_mask
	if(!mask?.shown && !submersion_wet_nearby())
		update_submersion_filter()
		return
	var/old_depth = submersion_depth_at(from)
	var/start_x = 0
	var/start_y = 0
	var/rise = 0
	var/start_rise = 0
	var/height
	if(!lying && old_depth > SUBMERSION_PRONE_FLUID_THRESHOLD && submersion_depth > SUBMERSION_PRONE_FLUID_THRESHOLD)
		height = SUBMERSION_WATERLINE(submersion_depth)
		rise = height - world.icon_size / 2
		start_rise = SUBMERSION_WATERLINE(old_depth) - world.icon_size / 2
		mask = show_submersion_mask()
	else
		var/list/cells = new /list(SUBMERSION_CELL_COUNT)
		var/step_x = x - from.x
		var/step_y = y - from.y
		fill_submersion_cells(cells, loc, submersion_depth, 0, 0)
		fill_submersion_cells(cells, from, old_depth, -step_x, -step_y)
		var/bands = cells.Join(",")
		if(bands == SUBMERSION_DRY_KEY)
			update_submersion_filter()
			return
		height = cells[SUBMERSION_CELL(0, 0)]
		start_x = step_x * world.icon_size
		start_y = step_y * world.icon_size
		mask = show_submersion_mask(bands, cells)
	submersion_clear_token++
	submersion_slide_end = world.time + slide
	var/list/frame = submersion_frame()
	var/list/origin = submersion_tile_origin()
	mask.transform = submersion_mask_matrix(start_rise, origin[1] + start_x, origin[2] + start_y, frame)
	animate(mask, transform = submersion_mask_matrix(rise, origin[1], origin[2], frame), time = slide)
	mask.height = height
	mask.base_x = origin[1]
	mask.base_y = origin[2]
	mask.angle = frame[1]
	mask.bobbing = FALSE
	addtimer(CALLBACK(src, PROC_REF(finish_submersion_slide), submersion_clear_token), slide)

/mob/living/proc/finish_submersion_slide(token)
	if(token != submersion_clear_token)
		return
	update_submersion_filter()

/mob/living/Destroy()
	hide_submersion_mask()
	QDEL_NULL(submersion_mask)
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
	var/waterline = SUBMERSION_WATERLINE(depth) - half - pixel_y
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
