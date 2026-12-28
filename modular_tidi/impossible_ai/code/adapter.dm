/// AI pathing, Rust nav first then DM fallback
/proc/bt_path_to(caller, end, dist, maxnodes, maxnodedepth = 30, mintargetdist, adjacent = TYPE_PROC_REF(/turf, reachableTurftest), id = null, turf/exclude = null, allow_multiz = TRUE, mob/living/claimant = null)
	var/list/native = nav_native_path(caller, end, maxnodes, maxnodedepth, mintargetdist, id, claimant)
	if(islist(native))
		SSnav.paths_served++
		return native
	if(SSnav?.native_paths)
		SSnav.paths_fallback++
	var/list/turf/avoid_turfs = claimant ? bt_path_blockers(caller, get_turf(caller), get_turf(end), maxnodes || maxnodedepth) : null
	return get_path_to(caller, end, dist, maxnodes, maxnodedepth, mintargetdist, adjacent, id, exclude, allow_multiz, claimant, avoid_turfs)

/// Returns a list of turfs with mobs blocking the path
/proc/bt_path_blockers(mob/living/caller, turf/start, turf/goal, budget)
	. = list()
	if(!isliving(caller) || !start)
		return
	for(var/mob/living/blocker as anything in SSspatial_grid.living_mobs_in_square(start, min(budget || 15, 15)))
		if(blocker == caller || blocker.loc == goal || !isturf(blocker.loc))
			continue
		if(!blocker.CanPass(caller, start))
			.[blocker.loc] = TRUE
	if(caller.ai_root?.short_sighted && SSnav.mirror_loaded)
		nav_add_unnoticed(caller, start, budget, .)

/proc/nav_add_unnoticed(mob/living/caller, turf/start, budget, list/into)
	var/list/raw = call_ext(IMPOSSIBLE_RUST, "byond:nav_unnoticed")(start.x, start.y, start.z, budget, caller.ai_claim_number())
	if(!islist(raw))
		impossible_ai_check(raw, "nav_unnoticed")
		return
	for(var/i = 1, i + 2 <= length(raw), i += 3)
		into[locate(raw[i], raw[i + 1], raw[i + 2])] = TRUE

/proc/nav_forget(mob/living/caller)
	if(SSnav?.live && caller.ai_claim_id)
		impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_forget")(caller.ai_claim_id), "nav_forget")

/proc/nav_native_path(mob/living/caller, end, maxnodes, maxnodedepth, mintargetdist, id, mob/living/claimant = null)
	if(!SSnav?.native_paths || !SSnav.mirror_loaded || !isliving(caller))
		return null
	var/turf/start = get_turf(caller)
	var/turf/goal = get_turf(end)
	if(!start || !goal || start == goal)
		return null
	var/budget = maxnodes || maxnodedepth
	if(budget && start.Distance_cardinal_3d(goal, caller) > budget)
		return list()
	var/stop_rule = claimant && mintargetdist
	var/use_blockers = !(caller.pass_flags & PASSMOB)
	if(use_blockers)
		SSnav.ensure_blockers()
	var/list/raw = call_ext(IMPOSSIBLE_RUST, "byond:nav_find_path")(start.x, start.y, start.z, goal.x, goal.y, goal.z, nav_native_max_cost(budget), caller.nav_path_profile(), list(), stop_rule ? mintargetdist : 0, caller.ai_claim_number(), use_blockers, caller.nav_abilities())
	if(!islist(raw))
		impossible_ai_check(raw, "nav_find_path")
		return null
	return nav_native_steps(raw, caller, goal, mintargetdist, stop_rule, budget, id)

/proc/nav_native_submit(mob/living/caller, end, budget, mintargetdist, mob/living/claimant)
	if(!SSnav?.native_paths || !SSnav.mirror_loaded || !isliving(caller))
		return 0
	var/turf/start = get_turf(caller)
	var/turf/goal = get_turf(end)
	if(!start || !goal || start == goal)
		return 0
	if(budget && start.Distance_cardinal_3d(goal, caller) > budget)
		return 0
	var/max_cost = budget ? nav_native_max_cost(budget) : 0
	var/use_blockers = !(caller.pass_flags & PASSMOB)
	if(use_blockers)
		SSnav.ensure_blockers()
	var/request = call_ext(IMPOSSIBLE_RUST, "byond:nav_path_submit")(start.x, start.y, start.z, goal.x, goal.y, goal.z, max_cost, caller.nav_path_profile(), list(), claimant ? mintargetdist : 0, caller.ai_claim_number(), use_blockers, caller.nav_abilities())
	if(!isnum(request) || request <= 0)
		impossible_ai_check(request, "nav_path_submit")
		return 0
	return request

/proc/nav_native_poll(request)
	var/raw = call_ext(IMPOSSIBLE_RUST, "byond:nav_path_poll")(request)
	if(isnum(raw) || islist(raw))
		return raw
	impossible_ai_check(raw, "nav_path_poll")
	return null

/proc/nav_native_cancel(request)
	call_ext(IMPOSSIBLE_RUST, "byond:nav_path_cancel")(request)

/proc/nav_native_max_cost(budget)
	return 25 * ((budget || 60) + 1) + 100

/proc/nav_native_steps(list/raw, mob/living/caller, turf/goal, mintargetdist, stop_rule, budget, id)
	if(!length(raw))
		return list()
	var/list/path = list()
	for(var/i = 1, i + 2 <= length(raw), i += 3)
		var/turf/step_turf = locate(raw[i], raw[i + 1], raw[i + 2])
		if(!step_turf)
			return null
		path += step_turf
		if(!stop_rule && mintargetdist && length(path) > 1 && step_turf.z == goal.z && step_turf.Distance_cardinal_3d(goal, caller) <= mintargetdist)
			break
	if(budget && length(path) > budget)
		return list()
	if(!nav_path_valid(path, caller, id))
		return null
	return path

/proc/nav_path_valid(list/path, mob/living/caller, id)
	var/descends = caller.ai_root?.short_sighted
	var/breaks_in = caller.breaks_in()
	var/digs = caller.digs_rock()
	var/scales = caller.scales_walls()
	var/clings = caller.clings_walls()
	for(var/i in 2 to length(path))
		var/turf/from = path[i - 1]
		var/turf/into = path[i]
		if(from.z == into.z && get_dist(from, into) > 1)
			if(!caller.can_leap_gap(from, into))
				return FALSE
			continue
		var/step_dir = get_dir(from, into) & ~(UP|DOWN)
		if(!(step_dir in GLOB.cardinals))
			return FALSE
		var/obj/structure/stairs/source_stairs = locate() in from
		if(descends && !source_stairs && from.pit_floor(step_dir) == into)
			if(into.density || into.is_blocked_turf(TRUE))
				return FALSE
			continue
		var/turf/rim = (into.z > from.z && !source_stairs) ? from.pit_rim(step_dir) : null
		if(rim == into && !into.density)
			if(!scales || into.is_blocked_turf(TRUE))
				return FALSE
			continue
		if(source_stairs ? source_stairs.get_transit_destination(step_dir) != into : (from.z != into.z && (rim != into || !clings)))
			return FALSE
		if((into.density && !(breaks_in && (into.nav_breakable() || (digs && into.nav_diggable())))) || !into.can_traverse_safely(caller))
			return FALSE
		if(istype(into, /turf/open/water))
			var/turf/open/water/water_turf = into
			if(water_turf.is_swim_exhausting(caller, step_dir))
				return FALSE
		var/reverse = GLOB.reverse_dir[step_dir]
		for(var/obj/thing in into)
			if(!thing.CanAStarPass(id, reverse, caller) && !(breaks_in && thing.nav_obstacle_rank() == NAV_RANK_BREAKABLE))
				return FALSE
		for(var/obj/thing in from)
			if(!thing.CanAStarPass(id, step_dir, caller) && !(breaks_in && thing.nav_obstacle_rank() == NAV_RANK_BREAKABLE))
				return FALSE
		if(i <= 3)
			for(var/mob/living/blocker in into)
				if(blocker != caller && !blocker.CanPass(caller, from))
					return FALSE
	return TRUE

/// Sends a claim to the Rust nav
/proc/nav_mirror_claim(turf/T, mob/living/claimer)
	if(!SSnav?.live)
		return
	impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_claim")(T.x, T.y, T.z, claimer.ai_claim_number()), "nav_claim")

/proc/nav_mirror_release_claim(mob/living/claimer)
	if(!SSnav?.live)
		return
	impossible_ai_check(call_ext(IMPOSSIBLE_RUST, "byond:nav_release_claim")(claimer.ai_claim_number()), "nav_release_claim")

/// Returns the Rust nav's claimer for a turf, for tests
/proc/nav_mirror_claim_owner(turf/T)
	return call_ext(IMPOSSIBLE_RUST, "byond:nav_claim_owner")(T.x, T.y, T.z)
