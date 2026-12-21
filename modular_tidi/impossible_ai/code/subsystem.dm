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

/datum/controller/subsystem/nav/Initialize()
	if(!impossible_ai_load() || !start_grid())
		can_fire = FALSE
	else
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_clear_claims")(), "nav_clear_claims")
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
		tints += NAV_NIBBLE(code >> 12)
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
		return
	flush_dirty()
	audit_step()

/datum/controller/subsystem/nav/proc/map_stamp(z)
	if(!live)
		return 0
	var/stamp = call_ext(IMPOSSIBLE_RUST, "byond:map_stamp")(z)
	return isnum(stamp) ? stamp : 0

/datum/controller/subsystem/nav/proc/map_picture(z)
	if(!live)
		return null
	var/picture = call_ext(IMPOSSIBLE_RUST, "byond:map_picture")(z)
	return istext(picture) && !impossible_ai_failed(picture) ? picture : null

/datum/controller/subsystem/nav/proc/map_changes(z, since)
	if(!live || !since)
		return null
	var/changes = call_ext(IMPOSSIBLE_RUST, "byond:map_changes")(z, since)
	return length(changes) && !impossible_ai_failed(changes) ? changes : null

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
