SUBSYSTEM_DEF(nav)
	name = "Native Pathfinding"
	init_order = INIT_ORDER_NAV
	priority = FIRE_PRIORITY_NAV
	wait = 1
	runlevels = RUNLEVEL_LOBBY | RUNLEVELS_DEFAULT
	var/live = FALSE
	var/mirror_loaded = FALSE
	var/native_paths = TRUE
	var/paths_async = 0
	var/blockers_pushed_at = -1
	var/list/blocker_coords = list()
	var/grid_levels = 0
	var/load_z = 1
	var/load_y = 1
	var/list/dirty_turfs = list()
	var/list/stair_turfs = list()
	var/audit_z = 1
	var/audit_y = 1
	var/audit_cooldown = 0
	var/audit_mismatches = 0
	var/paths_served = 0
	var/paths_fallback = 0
	var/blank_edges
	var/row_tints
	var/list/name_ids = list()
	var/list/names = list()
	var/list/datum/callback/on_loaded

/datum/controller/subsystem/nav/Initialize()
	if(!impossible_ai_load() || !start_grid())
		can_fire = FALSE
	else
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_clear_claims")(), "nav_clear_claims")
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:chart_clear")(), "chart_clear")
	return ..()

/datum/controller/subsystem/nav/stat_entry(msg)
	if(!live)
		msg += "OFF"
	else if(!mirror_loaded)
		msg += "loading z=[load_z] y=[load_y]"
	else
		msg += "[native_paths ? "ON" : "MIRROR ONLY"]|dirty:[length(dirty_turfs)]|served:[paths_served]|async:[paths_async]|fallback:[paths_fallback]|stale:[audit_mismatches]"
	return ..()

/datum/controller/subsystem/nav/proc/z_links()
	var/list/links = list()
	for(var/z in 1 to world.maxz)
		var/up = 0
		var/down = 0
		if(z <= length(SSmapping.multiz_levels))
			var/turf/corner = locate(1, 1, z)
			var/turf/above = get_step_multiz(corner, UP)
			var/turf/below = get_step_multiz(corner, DOWN)
			up = above ? above.z : 0
			down = below ? below.z : 0
		links += list(z, up, down)
	return links

/datum/controller/subsystem/nav/proc/start_grid()
	if(!impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_init")(world.maxx, world.maxy, world.maxz, z_links()), "nav_init"))
		return FALSE
	var/list/zeros = list()
	for(var/x in 1 to world.maxx)
		zeros += "0"
	blank_edges = jointext(zeros, "")
	grid_levels = world.maxz
	load_z = 1
	load_y = 1
	mirror_loaded = FALSE
	dirty_turfs = list()
	live = TRUE
	return TRUE

/datum/controller/subsystem/nav/proc/build_row(y, z)
	var/list/row = list()
	var/list/tints = list()
	for(var/x in 1 to world.maxx)
		var/turf/T = locate(x, y, z)
		var/code = T ? T.nav_cell_code() : 0
		row += NAV_NIBBLE((code >> 4) & 15)
		row += NAV_NIBBLE(code & 15)
		tints += NAV_NIBBLE((code >> 20) & 15)
		tints += NAV_NIBBLE((code >> 16) & 15)
		tints += NAV_NIBBLE((code >> 12) & 15)
		tints += NAV_NIBBLE((code >> NAV_CELL_TINT_SHIFT) & 15)
	row_tints = jointext(tints, "")
	return jointext(row, "")

/datum/controller/subsystem/nav/fire(resumed)
	if(world.maxz != grid_levels)
		if(!start_grid())
			can_fire = FALSE
			return
	if(!mirror_loaded)
		while(load_z <= world.maxz)
			var/row = build_row(load_y, load_z)
			if(!impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_load_rows")(load_z, load_y, load_y, row, blank_edges, row_tints), "nav_load_rows"))
				live = FALSE
				can_fire = FALSE
				return
			load_y++
			if(load_y > world.maxy)
				load_y = 1
				load_z++
			if(MC_TICK_CHECK)
				return
		mirror_loaded = TRUE
		push_stairs(stair_turfs.Copy())
		for(var/datum/callback/ready as anything in on_loaded)
			ready.InvokeAsync()
		on_loaded = null
		return
	flush_dirty()
	audit_step()

/datum/controller/subsystem/nav/proc/when_loaded(datum/callback/ready)
	if(mirror_loaded)
		ready.InvokeAsync()
	else
		LAZYADD(on_loaded, ready)

/datum/controller/subsystem/nav/proc/add_name(new_name)
	if(!length(new_name) || length(names) >= NAV_NAMES_MAX)
		return 0
	names += new_name
	name_ids[new_name] = length(names)
	return length(names)

/datum/controller/subsystem/nav/proc/liquid_name(tint)
	for(var/key in GLOB.liquid_types)
		var/datum/liquid/fluid = GLOB.liquid_types[key]
		if(fluid.map_tint == tint)
			return lowertext(fluid.name)

/datum/controller/subsystem/nav/proc/map_delta(z, since, chart)
	var/stamp = map_stamp(z, chart)
	if(!stamp || stamp == since)
		return null
	var/changes = map_changes(z, since, chart)
	var/cells = changes ? null : map_picture(z, chart)
	if(!changes && !cells)
		return null
	return list("z" = z, "stamp" = stamp, "since" = since, "changes" = changes, "cells" = cells)

/datum/controller/subsystem/nav/proc/map_stamp(z, chart)
	if(!live)
		return 0
	var/stamp = chart ? call_ext(IMPOSSIBLE_RUST, "byond:chart_stamp")(chart, z) : call_ext(IMPOSSIBLE_RUST, "byond:map_stamp")(z)
	return isnum(stamp) ? stamp : 0

/datum/controller/subsystem/nav/proc/map_picture(z, chart)
	if(!live)
		return null
	var/picture = chart ? call_ext(IMPOSSIBLE_RUST, "byond:chart_picture")(chart, z) : call_ext(IMPOSSIBLE_RUST, "byond:map_picture")(z)
	return length(picture) && !impossible_ai_failed(picture) ? picture : null

/datum/controller/subsystem/nav/proc/map_changes(z, since, chart)
	if(!live || !since)
		return null
	var/changes = chart ? call_ext(IMPOSSIBLE_RUST, "byond:chart_changes")(chart, z, since) : call_ext(IMPOSSIBLE_RUST, "byond:map_changes")(z, since)
	return length(changes) && !impossible_ai_failed(changes) ? changes : null

/datum/controller/subsystem/nav/proc/chart_new()
	if(!live || !mirror_loaded)
		return 0
	var/chart = call_ext(IMPOSSIBLE_RUST, "byond:chart_new")()
	return isnum(chart) ? chart : 0

/datum/controller/subsystem/nav/proc/chart_drop(chart)
	if(live)
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:chart_drop")(chart), "chart_drop")

/datum/controller/subsystem/nav/proc/chart_survey(chart, turf/eye, west, south, east, north)
	if(!live || !mirror_loaded)
		return FALSE
	var/changed = call_ext(IMPOSSIBLE_RUST, "byond:chart_survey")(chart, eye.x, eye.y, eye.z, west, south, east, north, max(1, world.time))
	return impossible_ai_check(changed, "chart_survey") && !!changed

/datum/controller/subsystem/nav/proc/chart_reveal(chart, z)
	if(live && mirror_loaded)
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:chart_reveal")(chart, z, max(1, world.time)), "chart_reveal")

/datum/controller/subsystem/nav/proc/chart_copy(chart, source)
	if(!live)
		return 0
	var/copied = call_ext(IMPOSSIBLE_RUST, "byond:chart_copy")(chart, source)
	return impossible_ai_check(copied, "chart_copy") ? copied : 0

/datum/controller/subsystem/nav/proc/chart_sight(chart, z)
	if(!live)
		return null
	var/sight = call_ext(IMPOSSIBLE_RUST, "byond:chart_sight")(chart, z)
	return length(sight) && !impossible_ai_failed(sight) ? sight : null

/datum/controller/subsystem/nav/proc/chart_name(chart, x, y, z)
	if(!live)
		return null
	var/name_id = call_ext(IMPOSSIBLE_RUST, "byond:chart_name")(chart, x, y, z)
	if(!isnum(name_id) || name_id <= 0)
		return null
	if(name_id == MAP_NAME_BUILDING)
		return "building"
	return name_id >= MAP_NAME_LIQUID ? liquid_name(name_id - MAP_NAME_LIQUID) : names[name_id]

/datum/controller/subsystem/nav/proc/ensure_blockers()
	if(blockers_pushed_at == world.time)
		return
	push_blockers()

/datum/controller/subsystem/nav/proc/push_blockers()
	blockers_pushed_at = world.time
	blocker_coords.len = 0
	for(var/mob/living/blocker as anything in GLOB.mob_living_list)
		if(!blocker.density || blocker.wallpressed || !(blocker.mobility_flags & MOBILITY_STAND) || !isturf(blocker.loc))
			continue
		blocker_coords += blocker.x
		blocker_coords += blocker.y
		blocker_coords += blocker.z
	call_ext(IMPOSSIBLE_RUST, "byond:nav_set_blockers")(blocker_coords)

/datum/controller/subsystem/nav/proc/flush_dirty()
	if(!length(dirty_turfs))
		return
	var/list/batch = dirty_turfs
	dirty_turfs = list()
	var/list/cells = list()
	var/list/doors = list()
	for(var/turf/T as anything in batch)
		var/code = T.nav_cell_code()
		cells += list(T.x, T.y, T.z, code & NAV_CELL_CODE_MASK, code >> NAV_CELL_TINT_SHIFT)
		var/obj/structure/mineral_door/door = locate() in T
		doors += list(T.x, T.y, T.z, (door && !door.brokenstate) ? max(1, door.obj_integrity || door.max_integrity) : 0)
	impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_update_cells")(cells), "nav_update_cells")
	impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_update_doors")(doors), "nav_update_doors")
	push_stairs(batch)

/datum/controller/subsystem/nav/proc/push_stairs(list/turfs)
	var/list/links = list()
	for(var/turf/T as anything in turfs)
		if(!stair_turfs[T])
			continue
		links += T.nav_stair_links()
		if(!(locate(/obj/structure/stairs) in T))
			stair_turfs -= T
	if(length(links))
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_update_stairs")(links), "nav_update_stairs")

/datum/controller/subsystem/nav/proc/audit_step()
	if(audit_cooldown-- > 0)
		return
	audit_cooldown = 20
	if(audit_z > world.maxz)
		audit_z = 1
	var/row = build_row(audit_y, audit_z)
	var/result = call_ext(IMPOSSIBLE_RUST, "byond:nav_audit_rows")(audit_z, audit_y, audit_y, row, blank_edges, row_tints)
	if(isnum(result) && result > 0)
		audit_mismatches += result
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_load_rows")(audit_z, audit_y, audit_y, row, blank_edges, row_tints), "nav_audit_resync")
	else
		impossible_ai_check(result, "nav_audit_rows")
	audit_y++
	if(audit_y > world.maxy)
		audit_y = 1
		audit_z++
