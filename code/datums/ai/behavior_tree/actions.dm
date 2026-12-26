/// Cached view()/oview() for BT actions, per viewer per tick
/proc/ai_view(a, b)
	return ai_visibility_scan(a, b, FALSE)

/proc/ai_oview(a, b)
	return ai_visibility_scan(a, b, TRUE)

/proc/ai_visibility_scan(a, b, exclude_self)
	var/range
	var/atom/center
	if(isnum(a))
		range = a
		center = b
	else
		center = a
		range = world.view
	if(!ismob(center))
		return exclude_self ? oview(range, center) : view(range, center)
	var/mob/M = center
	if(M.ai_view_cache_time != world.time)
		M.ai_view_cache_time = world.time
		M.ai_view_cache = list()
	var/key = "[exclude_self ? "o" : "v"][range]"
	var/list/hit = M.ai_view_cache[key]
	if(hit)
		return hit
	var/list/res = exclude_self ? oview(range, center) : view(range, center)
	M.ai_view_cache[key] = res
	return res

// ==============================================================================
// BEHAVIOR TREE ACTIONS
// ==============================================================================
// This file contains the base bt_action class and generic action implementations.
// IS12-specific actions have been removed. Implement roguetown-specific actions here as needed.

//================================================================
// BASE ACTION DATUM
//================================================================
// All specific actions (like attacking, finding targets, etc.) inherit from this.
/bt_action
	parent_type = /datum
	var/interruptible = TRUE
	var/idle = FALSE

/bt_action/proc/evaluate(mob/living/user, atom/target, list/blackboard)
	return NODE_FAILURE

/bt_action/proc/abort(mob/living/user, list/blackboard)
	return

/// Simplified ClickOn for NPCs. Only works on adjacent targets unless the NPC is in throw mode.
/proc/npc_click_on(mob/living/user, atom/target, params)
	var/list/modifiers = params2list(params)
	if(!user || !user.ai_root || !target)
		return
	
	if(!modifiers["catcher"] && target.IsObscured())
		return

	if(!user.loc.AllowClick())
		return

	if(user.dir == get_dir(target,user))
		user.face_atom(target)
		return

	if(world.time < user.ai_root.next_attack_tick)
		return
	user.ai_root.next_attack_tick = world.time + user.ai_root.next_attack_delay

	if(user.next_move > world.time)
		return

	if(user.incapacitated(ignore_restraints = 1))
		return
	
	if(user.restrained())
		user.changeNext_move(CLICK_CD_HANDCUFFED)
		return

	if(!user.atkswinging)
		user.face_atom(target)

	if(user.in_throw_mode)
		user.throw_item(target)
		return

	if(!user.Adjacent(target))
		return

	var/obj/item/W = user.get_active_held_item()
	
	// Set the click cooldown from the intent
	if(W)
		var/adf = user.used_intent.clickcd
		if(istype(user.rmb_intent, /datum/rmb_intent/aimed))
			adf = round(adf * CLICK_CD_MOD_AIMED)
		else if(istype(user.rmb_intent, /datum/rmb_intent/swift))
			adf = max(round(adf * CLICK_CD_MOD_SWIFT), CLICK_CD_INTENTCAP)
		user.changeNext_move(adf, user.active_hand_index)

	if(W && ismob(target))
		if(!user.used_intent.noaa)
			user.do_attack_animation(get_turf(target), user.used_intent.animname, W, used_intent = user.used_intent)

	user.resolveAdjacentClick(target, W, params)

// ==============================================================================
// MOVEMENT ACTIONS
// ==============================================================================

/bt_action/check_move_valid/evaluate(mob/living/user, atom/target, list/blackboard)
	if(user.stat == DEAD || world.time < user.ai_root.next_move_tick)
		return NODE_FAILURE
	if(user.client || user.incapacitated())
		return NODE_FAILURE
	if(!isturf(user.loc) || !user.npc_can_move())
		return NODE_FAILURE
	if(user.pulledby?.grab_state > GRAB_PASSIVE)
		return NODE_FAILURE
	return NODE_SUCCESS

/bt_action/process_movement/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(user.throwing)
		root.advance_next_move_tick()
		return NODE_SUCCESS
	var/turf/current_turf = get_turf(user)
	var/turf/next_step = root.path[1]
	if(current_turf == next_step)
		root.path.Cut(1, 2)
		if(!length(root.path))
			user.clear_ai_path()
			return NODE_SUCCESS
		next_step = root.path[1]
	root.advance_next_move_tick()
	if(user.climbing && isopenspace(current_turf))
		if(user.mid_climb)
			return NODE_SUCCESS
		if(user.grip_failing() || (next_step.density && user.way_in_beside(next_step)))
			user.npc_let_go()
			return NODE_SUCCESS
		if(next_step.density && next_step.z == current_turf.z)
			if(world.time >= user.next_door_bash && !user.break_in(user.weakest_wall(next_step)))
				user.clear_ai_path()
				step_failed(user, root)
				return NODE_FAILURE
			return NODE_SUCCESS
	if(get_dist(current_turf, next_step) > 1)
		if(current_turf.z == next_step.z && user.can_leap_gap(current_turf, next_step) && user.ai_leap(next_step))
			root.path_failures = 0
			return NODE_SUCCESS
		user.clear_ai_path()
		step_failed(user, root)
		return NODE_FAILURE
	if(root.short_sighted && next_step.z < current_turf.z && !(locate(/obj/structure/stairs) in current_turf))
		var/step_dir = get_dir(current_turf, next_step) & ~(UP|DOWN)
		if(current_turf.pit_floor(step_dir) == next_step)
			var/turf/open/transparent/openspace/gap = get_step(current_turf, step_dir)
			if(!user.can_zTravel(next_step, DOWN, gap))
				user.clear_ai_path()
				step_failed(user, root)
				return NODE_FAILURE
			INVOKE_ASYNC(gap, TYPE_PROC_REF(/turf/open/transparent/openspace, climb_down), user)
			return NODE_SUCCESS
	if(next_step.z > current_turf.z && !(locate(/obj/structure/stairs) in current_turf))
		var/scale_dir = get_dir(current_turf, next_step) & ~(UP|DOWN)
		if(current_turf.pit_rim(scale_dir) == next_step)
			var/turf/hold = GET_TURF_ABOVE(current_turf)
			if(!(next_step.density ? user.clings_walls() : user.scales_walls()) || !user.can_zTravel(hold, UP))
				user.clear_ai_path()
				step_failed(user, root)
				return NODE_FAILURE
			if(!user.mid_climb && (!next_step.density || (user.grip_ready() && !(locate(/mob/living) in hold))))
				INVOKE_ASYNC(get_step(current_turf, scale_dir), TYPE_PROC_REF(/atom, attack_hand), user)
			return NODE_SUCCESS
	if(!next_step.can_traverse_safely(user))
		user.clear_ai_path()
		step_failed(user, root)
		return NODE_FAILURE
	if(step(user, get_dir(current_turf, next_step) & ~(UP|DOWN)) || get_turf(user) == next_step)
		root.path_failures = 0
		user.npc_shut_door_behind(current_turf)
		var/turf/landed = get_turf(user)
		if(landed.z == current_turf.z && landed.x != current_turf.x && landed.y != current_turf.y)
			root.next_move_tick += root.next_move_delay
			user.set_glide_size(DELAY_TO_GLIDE_SIZE(root.next_move_delay * 2))
		return NODE_SUCCESS
	if((root.short_sighted || user.smashes_walls() || user.digs_rock()) && user.break_in(next_step))
		return NODE_FAILURE
	if(root.can_climb_structures && !user.npc_on_patrol() && world.time >= root.next_climb && climb(user, next_step, current_turf))
		root.next_climb = world.time + AI_CLIMB_INTERVAL
	step_failed(user, root)
	return NODE_FAILURE

/bt_action/process_movement/proc/step_failed(mob/living/user, datum/behavior_tree/node/parallel/root/root)
	if(world.time < user.next_door_bash)
		return
	root.path_failures++
	if(root.path_failures < AI_MAX_PATH_FAILURES)
		return
	root.path_failures = 0
	root.cancel_actions()

/bt_action/process_movement/proc/climb(mob/living/user, turf/next_step, turf/current_turf)
	for(var/turf/climb_turf as anything in list(next_step, current_turf))
		for(var/obj/structure/climbed in climb_turf)
			var/turf/landing = climbed.climb_landing(user)
			if(climbed.climbable && landing?.can_traverse_safely(user))
				INVOKE_ASYNC(climbed, TYPE_PROC_REF(/obj/structure, climb_structure), user)
				return TRUE
		for(var/obj/machinery/climbed in climb_turf)
			if(climbed.climbable)
				INVOKE_ASYNC(climbed, TYPE_PROC_REF(/obj/machinery, climb_structure), user)
				return TRUE
	return FALSE

/bt_action/check_has_path/evaluate(mob/living/user, atom/target, list/blackboard)
	if(!user.ai_root)
		return NODE_FAILURE
	if(!user.ai_root.path || !length(user.ai_root.path))
		return NODE_FAILURE
	return NODE_SUCCESS

// =============================================================================
// THINKING ACTIONS
// =============================================================================
/bt_action/check_think_valid/evaluate(mob/living/user, atom/target, list/blackboard)
	if(user.stat == DEAD || world.time < user.ai_root.next_think_tick || user.incapacitated(ignore_restraints = 1))
		return NODE_FAILURE
	
	user.ai_root.schedule_next_think()
	return NODE_SUCCESS

/proc/ai_stair_exit_toward(turf/origin, turf/target_turf, range, mob/watcher)
	if(!origin || !target_turf || origin.z == target_turf.z || abs(origin.z - target_turf.z) > 1)
		return
	var/turf/best
	var/best_dist = INFINITY
	for(var/turf/stair_turf as anything in SSnav.stair_turfs)
		if(stair_turf.z != origin.z || get_dist(origin, stair_turf) > range)
			continue
		var/obj/structure/stairs/stair = locate() in stair_turf
		if(!stair)
			continue
		var/turf/exit = stair.get_target_loc(target_turf.z > origin.z ? stair.dir : REVERSE_DIR(stair.dir))
		if(!exit)
			continue
		var/dist = get_dist(exit, target_turf)
		if(dist >= best_dist || (watcher && !can_see(watcher, stair_turf, range)))
			continue
		best = exit
		best_dist = dist
	return best

/mob/living/proc/npc_hears(mob/living/target)
	return world.time - target.last_audible_step <= 1.5 SECONDS && get_dist(src, target) <= (target.m_intent == MOVE_INTENT_RUN ? 5 : 3)

/mob/living/proc/npc_notices(atom/target)
	if(!fov_hides(target))
		return TRUE
	if(!isliving(target))
		return FALSE
	var/list/board = ai_root?.blackboard
	if(board && board[AIBLK_LAST_ATTACKER] == target && world.time - board[AIBLK_LAST_ATTACKED_AT] <= 3 SECONDS)
		return TRUE
	return npc_hears(target)

/mob/living/proc/npc_aggroed()
	var/list/board = ai_root?.blackboard
	return board && (isliving(board[AIBLK_BASIC_MOB_CURRENT_TARGET]) || board[AIBLK_PURSUIT_LAST_KNOWN_LOC])

/mob/living/proc/npc_smells(atom/target)
	return scent_range && isliving(target) && target.z == z && get_dist(src, target) <= scent_range

/mob/living/proc/npc_perceives(atom/target, range)
	if(QDELETED(target) || target.z != z || get_dist(src, target) > range)
		return FALSE
	return npc_smells(target) || (npc_notices(target) && !los_blocked(src, target, TRUE))

/datum/behavior_tree/node/parallel/root/proc/sight_range()
	return blackboard[AIBLK_AGGRO_RANGE] || 9

/datum/behavior_tree/node/parallel/root/proc/note_sighting(atom/seen)
	blackboard[AIBLK_PURSUIT_SEEN_TARGET] = seen
	blackboard[AIBLK_PURSUIT_LAST_SEEN_AT] = world.time
	blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] = get_turf(seen)

/datum/behavior_tree/node/parallel/root/proc/target_tracked(atom/tracked)
	if(!isliving(tracked))
		return TRUE
	if(pawn.npc_perceives(tracked, sight_range()))
		note_sighting(tracked)
		return TRUE
	return just_saw(tracked)

/datum/behavior_tree/node/parallel/root/proc/just_saw(atom/seen)
	return blackboard[AIBLK_PURSUIT_SEEN_TARGET] == seen && world.time - blackboard[AIBLK_PURSUIT_LAST_SEEN_AT] <= 3 SECONDS

/datum/behavior_tree/node/parallel/root/proc/refresh_target_memory()
	var/atom/held = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!held || world.time < (blackboard[AIBLK_PURSUIT_MEMORY_AT] || 0))
		return
	blackboard[AIBLK_PURSUIT_MEMORY_AT] = world.time + 0.5 SECONDS
	target_tracked(held)

/datum/behavior_tree/node/parallel/root/proc/idle_glance()
	if(world.time < next_glance || pawn.client || length(path) || pawn.doing || blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
		return
	next_glance = world.time + rand(3 SECONDS, 8 SECONDS)
	pawn.setDir(pick(GLOB.cardinals))

/datum/behavior_tree/node/parallel/root
	var/next_glance = 0

/datum/behavior_tree/node/action/pursue_search
	my_action = /bt_action/pursue_search

/bt_action/pursue_search/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
		blackboard -= AIBLK_PURSUIT_LOST_AT
		blackboard -= AIBLK_PURSUIT_SEARCH_FROM
		blackboard -= AIBLK_PURSUIT_HOLD
		return NODE_FAILURE
	var/turf/last_known = blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC]
	if(!last_known)
		return NODE_FAILURE
	var/mob/living/lost = blackboard[AIBLK_PURSUIT_SEEN_TARGET]
	if(isliving(lost) && !QDELETED(lost) && lost.z != user.z && last_known.z == user.z)
		last_known = ai_stair_exit_toward(last_known, get_turf(lost), 4)
		blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] = last_known
		blackboard -= AIBLK_PURSUIT_LOST_AT
		root.path_request_refused = null
	var/datum/targetting_datum/targetting = blackboard[AIBLK_TARGETTING_DATUM]
	if(blackboard[AIBLK_BASIC_MOB_FLEEING] || !isliving(lost) || QDELETED(lost) || !last_known || lost.stat == DEAD || (targetting && lost.z == user.z && !targetting.can_attack(user, lost)))
		forget(user, blackboard)
		return NODE_FAILURE
	if(!blackboard[AIBLK_PURSUIT_LOST_AT])
		blackboard[AIBLK_PURSUIT_LOST_AT] = world.time
		root.path_request_refused = null
	if(!blackboard[AIBLK_PURSUIT_HOLD] && (user.npc_keeps_ground(last_known) || root.path_request_refused == last_known || (blackboard[AIBLK_FAILED_PATH_DEST] == last_known && blackboard[AIBLK_FAILED_PATH_TIME] >= blackboard[AIBLK_PURSUIT_LOST_AT])))
		blackboard[AIBLK_PURSUIT_HOLD] = TRUE
	if(blackboard[AIBLK_PURSUIT_HOLD])
		if(root.path || root.move_destination)
			user.clear_ai_path()
		if(world.time - blackboard[AIBLK_PURSUIT_LOST_AT] < 20 SECONDS)
			var/facing = get_dir(user, last_known) & ~(UP|DOWN)
			if(facing && !(user.dir & facing))
				user.setDir(facing)
			return NODE_RUNNING
		forget(user, blackboard)
		return NODE_FAILURE
	if(!blackboard[AIBLK_PURSUIT_SEARCH_FROM])
		if(world.time - blackboard[AIBLK_PURSUIT_LOST_AT] < 10 SECONDS)
			if(get_turf(user) == last_known)
				blackboard[AIBLK_PURSUIT_SEARCH_FROM] = world.time
				if(root.path || root.move_destination)
					user.clear_ai_path()
			else
				root.hybrid_move(last_known)
			return NODE_RUNNING
		blackboard[AIBLK_PURSUIT_SEARCH_FROM] = world.time
		if(root.path || root.move_destination)
			user.clear_ai_path()
	if(world.time - blackboard[AIBLK_PURSUIT_SEARCH_FROM] < 10 SECONDS)
		search_step(user, root, blackboard)
		return NODE_RUNNING
	forget(user, blackboard)
	return NODE_FAILURE

/bt_action/pursue_search/proc/search_step(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(world.time < (blackboard[AIBLK_PURSUIT_SEARCH_AT] || 0))
		return
	blackboard[AIBLK_PURSUIT_SEARCH_AT] = world.time + 1 SECONDS
	if(!prob(40) || world.time < root.next_move_tick)
		return
	if(user.client || user.incapacitated() || user.pulledby || !isturf(user.loc) || !(user.mobility_flags & MOBILITY_MOVE))
		return
	var/turf/step_turf = get_step(user, pick(GLOB.cardinals))
	if(step_turf && !step_turf.density && user.Move(step_turf, get_dir(user, step_turf)))
		root.advance_next_move_tick()

/bt_action/pursue_search/proc/forget(mob/living/user, list/blackboard)
	SSai.release_claim(user)
	blackboard -= AIBLK_PURSUIT_SEEN_TARGET
	blackboard -= AIBLK_PURSUIT_LAST_SEEN_AT
	blackboard -= AIBLK_PURSUIT_LAST_KNOWN_LOC
	blackboard -= AIBLK_PURSUIT_LOST_AT
	blackboard -= AIBLK_PURSUIT_SEARCH_FROM
	blackboard -= AIBLK_PURSUIT_SEARCH_AT
	blackboard -= AIBLK_PURSUIT_HOLD
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()

/bt_action/pursue_search/abort(mob/living/user, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()
