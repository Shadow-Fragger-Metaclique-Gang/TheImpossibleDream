/atom/movable
	var/submersion_whole = FALSE

/mob/living
	var/submersion_level = SUBMERSION_NONE
	var/submersion_line = 0
	var/submersion_clear_token = 0
	var/underwater_bobbing = FALSE
	var/submersion_exempt = NONE
	var/submersion_boat = FALSE
	var/submersion_bob_start = 0
	var/submersion_slide_end = 0
	var/obj/effect/submersion_mask/submersion_mask
	var/submersion_shift = 0
	var/submersion_squeeze = 1

/obj
	var/submersion_tiled = FALSE
	var/submersion_cut = FALSE
	var/obj/effect/submersion_mask/submersion_cut_mask
	var/submersion_waterline
	var/submersion_frame_key

/obj/structure/table
	submersion_tiled = TRUE

GLOBAL_LIST_INIT(submersion_signatures, submersion_signature_table())
GLOBAL_LIST_INIT(submersion_waterlines, submersion_waterline_table())

/datum/controller/subsystem/liquid
	var/list/icon_sizes = list()
	var/list/upright_frame = list(0, 1, FALSE)
	var/alist/frames = alist()
	var/list/mask_shapes = list()
	var/list/mask_icons = list()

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

/turf/proc/submersion_line()
	var/depth = visual_fluid_depth()
	return depth > SUBMERSION_PRONE_FLUID_THRESHOLD ? SUBMERSION_WATERLINE(depth) : 0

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
		return depth > FLUID_BAND_EDGE_6 ? SUBMERSION_FULL : SUBMERSION_PARTIAL
	return SUBMERSION_NONE

/mob/living/proc/compute_submersion_line(turf/T = loc)
	if(!isturf(T) || submersion_exempt || PLATFORM_OVER_LIQUID(T))
		return 0
	return T.submersion_line()

/atom/movable/proc/set_submersion_whole(whole)
	submersion_whole = whole
	if(whole)
		add_filter(SUBMERSION_WHOLE_FILTER_ID, 1, color_matrix_filter(list(1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,SUBMERSION_WHOLE_OPACITY, 0,0,0,0)))
	else
		remove_filter(SUBMERSION_WHOLE_FILTER_ID)

/mob/living/proc/update_submersion(ease_time = 0)
	var/turf/T = loc
	var/whole = isturf(T) && COVERED_BY_LIQUID(T) && (!submersion_exempt || !T.liquid_cell.basin_level)
	var/new_level = compute_submersion_level()
	var/new_line = whole ? 0 : compute_submersion_line()
	if(submersion_boat && new_level != SUBMERSION_FULL)
		new_level = SUBMERSION_NONE
		new_line = 0
	if(whole != submersion_whole)
		set_submersion_whole(whole)
		ease_time = 0
	if(new_level == submersion_level && new_line == submersion_line)
		if(new_line && world.time >= submersion_slide_end)
			update_submersion_filter(ease_time)
		return
	var/ears_changed = (new_level == SUBMERSION_FULL) != (submersion_level == SUBMERSION_FULL)
	submersion_level = new_level
	submersion_line = new_line
	if(ears_changed && client)
		refresh_ambient_loop()
	if(new_level >= SUBMERSION_PARTIAL)
		underwater_float_start()
	else
		underwater_float_stop()
	update_submersion_filter(ease_time)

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
	return submersion_waterline_px(depth) + (depth >= SUBMERSION_FLUID_THRESHOLD ? 100 : 0) + (depth > FLUID_BAND_EDGE_6 ? 200 : 0)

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

/datum/controller/subsystem/liquid/proc/frame_of(matrix/M)
	var/scale = round(sqrt(M.b * M.b + M.e * M.e), 0.01) || 1
	var/angle = round(90 - arctan(M.b, M.e), SUBMERSION_ANGLE_STEP)
	var/flipped = M.a * M.e - M.b * M.d < 0
	if(scale != 1)
		return list(angle, scale, flipped)
	var/key = angle * 2 + flipped
	. = frames[key]
	if(!.)
		. = list(angle, 1, flipped)
		frames[key] = .

/datum/controller/subsystem/liquid/proc/measure_icon(sheet_file)
	var/list/size = list(world.icon_size, world.icon_size)
	if(sheet_file)
		var/icon/sheet = icon(sheet_file)
		size = list(sheet.Width(), sheet.Height())
	icon_sizes["[sheet_file]"] = size
	return size

/datum/controller/subsystem/liquid/proc/mask_shape(list/size, rise)
	var/reach = max(size[1], size[2]) / 2
	var/width = max(SUBMERSION_MASK_SIZE, CEILING(reach * 2, 16))
	var/depth = max(SUBMERSION_MASK_SIZE / 2, CEILING(rise + reach + SUBMERSION_BOB_HEIGHT, 8))
	if(width == SUBMERSION_MASK_SIZE && depth == SUBMERSION_MASK_SIZE / 2)
		return null
	var/key = "[width]x[depth]"
	. = mask_shapes[key]
	if(!.)
		. = list(width, depth)
		mask_shapes[key] = .

/datum/controller/subsystem/liquid/proc/mask_icon(list/shape)
	var/key = "[shape[1]]x[shape[2]]"
	. = mask_icons[key]
	if(.)
		return
	var/icon/cutter = icon('icons/effects/icon_cutter.dmi', "icon_cutter")
	if(shape[1] > SUBMERSION_MASK_SIZE)
		cutter.Scale(shape[1], SUBMERSION_MASK_SIZE)
	var/extra = shape[2] - SUBMERSION_MASK_SIZE / 2
	if(extra > 0)
		cutter.Crop(1, 1 - extra, shape[1], SUBMERSION_MASK_SIZE + extra)
		cutter.DrawBox(SUBMERSION_MASK_SOLID, 1, 1, shape[1], extra)
	mask_icons[key] = cutter
	return cutter

/atom/movable/proc/apply_submersion_shape(obj/effect/submersion_mask/mask, list/shape)
	var/key = shape ? "[shape[1]]x[shape[2]]" : null
	if(mask.shape == key)
		return
	mask.shape = key
	if(shape)
		mask.icon = SSliquid.mask_icon(shape)
		mask.icon_state = ""
	else
		mask.icon = initial(mask.icon)
		mask.icon_state = initial(mask.icon_state)

/proc/submersion_bank(turf/T)
	return !T || T.density || PLATFORM_OVER_LIQUID(T) || !T.submersion_line()

/mob/living/proc/fit_submersion_banks(width, list/size)
	var/turf/T = loc
	var/east = submersion_bank(get_step(T, EAST))
	var/west = submersion_bank(get_step(T, WEST))
	var/centre = size[1] / 2 + pixel_x + pixel_w
	submersion_squeeze = east && west ? world.icon_size / width : 1
	if(east && west)
		submersion_shift = world.icon_size / 2 - centre
	else if(east)
		submersion_shift = min(0, world.icon_size - centre - width / 2)
	else if(west)
		submersion_shift = max(0, width / 2 - centre)
	else
		submersion_shift = 0

/obj/effect/submersion_mask
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	vis_flags = VIS_UNDERLAY
	appearance_flags = RESET_TRANSFORM
	icon = 'icons/effects/icon_cutter.dmi'
	icon_state = "icon_cutter"
	var/shown = FALSE
	var/rise = 0
	var/angle = 0
	var/bobbing = FALSE
	var/shift = 0
	var/squeeze = 1
	var/shape

/proc/submersion_mask_matrix(rise, bob, list/frame, shift = 0, squeeze = 1)
	var/matrix/placed = matrix(squeeze, 0, shift, 0, 1, rise - bob)
	if(frame[1])
		placed.Turn(-frame[1])
	if(frame[2] != 1)
		placed.Scale(1 / frame[2])
	if(frame[3])
		placed.Scale(-1, 1)
	return placed

/mob/living/proc/show_submersion_mask()
	var/obj/effect/submersion_mask/mask = submersion_mask
	if(!mask)
		mask = new
		mask.render_target = "*[REF(mask)]"
		submersion_mask = mask
	mask.shown = TRUE
	vis_contents |= mask
	add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(0, 0, null, mask.render_target, MASK_INVERSE))
	update_vision_cone()
	return mask

/mob/living/proc/hide_submersion_mask()
	if(!submersion_mask?.shown)
		return
	submersion_mask.shown = FALSE
	remove_filter(SUBMERSION_FILTER_ID)
	vis_contents -= submersion_mask
	if(!QDELETED(src))
		update_vision_cone()

/mob/living/proc/update_submersion_filter(ease_time = 0)
	var/obj/effect/submersion_mask/mask = submersion_mask
	if(!submersion_line && (!ease_time || !mask?.shown))
		submersion_clear_token++
		submersion_slide_end = 0
		hide_submersion_mask()
		return
	var/list/size = SUBMERSION_ICON_SIZE(src)
	var/matrix/turned = transform
	var/list/frame = SUBMERSION_FRAME(turned)
	var/rise = submersion_line - size[2] / 2 - pixel_y - pixel_z
	var/list/shape = SUBMERSION_MASK_SHAPE(size, rise)
	var/width = shape ? shape[1] : SUBMERSION_MASK_SIZE
	if(submersion_line)
		fit_submersion_banks(width, size)
	var/fresh = !mask?.shown || !filters[SUBMERSION_FILTER_ID]
	if(!fresh && mask.rise == rise && mask.angle == frame[1] && mask.bobbing == underwater_bobbing && mask.shift == submersion_shift && mask.squeeze == submersion_squeeze)
		return
	submersion_clear_token++
	submersion_slide_end = 0
	if(fresh)
		mask = show_submersion_mask()
	apply_submersion_shape(mask, shape)
	if(fresh && ease_time)
		mask.transform = submersion_mask_matrix(rise - submersion_line, 0, frame, submersion_shift, submersion_squeeze)
	else if(!fresh && mask.angle != frame[1])
		ease_time = 0
	mask.rise = rise
	mask.angle = frame[1]
	mask.shift = submersion_shift
	mask.squeeze = submersion_squeeze
	var/phase = (world.time - submersion_bob_start) % (SUBMERSION_BOB_HALF * 2)
	mask.bobbing = underwater_bobbing && !ease_time
	if(ease_time)
		animate(mask, transform = submersion_mask_matrix(rise, underwater_bobbing ? submersion_bob_offset(phase) : 0, frame, submersion_shift, submersion_squeeze), time = ease_time)
		submersion_slide_end = world.time + ease_time
		addtimer(CALLBACK(src, PROC_REF(finish_submersion_slide), submersion_clear_token), ease_time)
	else if(underwater_bobbing)
		animate_submersion_bob(mask, rise, phase, frame)
	else
		mask.transform = submersion_mask_matrix(rise, 0, frame, submersion_shift, submersion_squeeze)

/mob/living/proc/animate_submersion_bob(obj/effect/submersion_mask/mask, rise, phase, list/frame)
	var/matrix/rest = submersion_mask_matrix(rise, 0, frame, mask.shift, mask.squeeze)
	var/matrix/crest = submersion_mask_matrix(rise, SUBMERSION_BOB_HEIGHT, frame, mask.shift, mask.squeeze)
	var/matrix/start = submersion_mask_matrix(rise, submersion_bob_offset(phase), frame, mask.shift, mask.squeeze)
	mask.transform = start
	if(phase < SUBMERSION_BOB_HALF)
		animate(mask, transform = crest, time = SUBMERSION_BOB_HALF - phase, loop = -1)
		animate(transform = rest, time = SUBMERSION_BOB_HALF)
		animate(transform = start, time = phase)
		return
	animate(mask, transform = rest, time = SUBMERSION_BOB_HALF * 2 - phase, loop = -1)
	animate(transform = crest, time = SUBMERSION_BOB_HALF)
	animate(transform = start, time = phase - SUBMERSION_BOB_HALF)

/mob/living/proc/finish_submersion_slide(token)
	if(token != submersion_clear_token)
		return
	update_submersion_filter()

/mob/living/Destroy()
	hide_submersion_mask()
	QDEL_NULL(submersion_mask)
	return ..()

/obj/proc/update_submersion_cut(ease_time = 0)
	var/turf/T = loc
	var/whole = isturf(T) && !(obj_flags & IGNORE_SINK) && COVERED_BY_LIQUID(T)
	if(whole != submersion_whole)
		set_submersion_whole(whole)
	if(whole || !isturf(T) || (obj_flags & IGNORE_SINK) || PLATFORM_OVER_LIQUID(T))
		clear_submersion_cut()
		return
	var/line = T.submersion_line()
	if(!line || submersion_continues_south())
		clear_submersion_cut()
		return
	var/list/size = SUBMERSION_ICON_SIZE(src)
	var/waterline = line - size[2] / 2 - pixel_y
	var/matrix/turned = transform
	var/list/frame = SUBMERSION_FRAME(turned)
	var/frame_key = frame[1] * 2 + (frame[3] ? 1 : 0)
	if(submersion_cut && submersion_waterline == waterline && submersion_frame_key == frame_key)
		return
	var/matrix/placed = submersion_mask_matrix(waterline, 0, frame)
	var/easing = ease_time && submersion_cut_mask && submersion_frame_key == frame_key
	submersion_cut = TRUE
	submersion_waterline = waterline
	submersion_frame_key = frame_key
	if(!submersion_cut_mask)
		submersion_cut_mask = new
		submersion_cut_mask.render_target = "*[REF(submersion_cut_mask)]"
		vis_contents += submersion_cut_mask
		add_filter(SUBMERSION_FILTER_ID, 1, alpha_mask_filter(0, 0, null, submersion_cut_mask.render_target, MASK_INVERSE))
	apply_submersion_shape(submersion_cut_mask, SUBMERSION_MASK_SHAPE(size, waterline))
	if(easing)
		animate(submersion_cut_mask, transform = placed, time = ease_time)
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
	submersion_frame_key = null
	remove_filter(SUBMERSION_FILTER_ID)
	if(submersion_cut_mask)
		vis_contents -= submersion_cut_mask
		QDEL_NULL(submersion_cut_mask)

/obj/effect/update_submersion_cut(ease_time = 0)
	return

/obj/projectile/update_submersion_cut(ease_time = 0)
	return

/obj/structure/hotspring/update_submersion_cut(ease_time = 0)
	return

/obj/structure/stairs/update_submersion_cut(ease_time = 0)
	clear_submersion_cut()
	var/turf/T = loc
	layer = isturf(T) && T.fluid_depth() > SUBMERSION_PRONE_FLUID_THRESHOLD ? WATER_OVERLAY_LAYER - 0.01 : initial(layer)

/turf/proc/refresh_submersion(ease_time = 0)
	for(var/mob/living/L in src)
		L.update_submersion(ease_time)
	for(var/obj/O in src)
		O.update_submersion_cut(ease_time)
	refresh_bank_side(get_step(src, EAST), ease_time)
	refresh_bank_side(get_step(src, WEST), ease_time)

/proc/refresh_bank_side(turf/T, ease_time)
	for(var/mob/living/L in T)
		if(L.submersion_line)
			L.update_submersion_filter(ease_time)

/mob/living/Moved(atom/OldLoc, Dir)
	. = ..()
	if(glide_size > 0 && isturf(OldLoc) && isturf(loc) && OldLoc.z == z && get_dist(OldLoc, loc) == 1)
		update_submersion(round(world.icon_size / glide_size * world.tick_lag, world.tick_lag))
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
	if(isturf(loc) || submersion_cut || submersion_whole)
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
	if(submersion_level || submersion_line || (isturf(T) && (T.liquid_cell || istype(T, /turf/open/water) || isopenspace(T))))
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
	if(submersion_cut || submersion_whole || (isturf(T) && (istype(T, /turf/open/water) || LIQUID_DEPTH(T) > SUBMERSION_PRONE_FLUID_THRESHOLD)))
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
