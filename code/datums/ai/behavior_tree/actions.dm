/// All BT-side visibility scans funnel through these: they cache per viewer per
/// tick (several actions in one think ask for the same view) and let the bench
/// count and ablate them. Accepts BYOND's (Dist, Center) or bare (Center) forms.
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

/// Helper to simulate carbon NPC ClickOn with less overhead for AI
/// Note that this is only for adjacent targets
/// At range, clicks should probably be bypassed entirely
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
		if(modifiers["right"])
			if(user.oactive)
				user.throw_item(target, TRUE)
				return
		user.throw_item(target)
		return

	if(!user.Adjacent(target))
		return

	var/obj/item/W = user.get_active_held_item()
	
	// Simulate cooldowns based on intent
	if(W)
		var/adf = user.used_intent.clickcd
		if(istype(user.rmb_intent, /datum/rmb_intent/aimed))
			adf = round(adf * CLICK_CD_MOD_AIMED)
		else if(istype(user.rmb_intent, /datum/rmb_intent/swift))
			adf = max(round(adf * CLICK_CD_MOD_SWIFT), CLICK_CD_INTENTCAP)
		user.changeNext_move(adf)

	// Attack animation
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
	if(!isturf(user.loc) || !(user.mobility_flags & MOBILITY_MOVE))
		return NODE_FAILURE
	if(user.pulledby?.grab_state > GRAB_PASSIVE)
		return NODE_FAILURE
	return NODE_SUCCESS

/bt_action/process_movement/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/turf/current_turf = get_turf(user)
	var/turf/next_step = root.path[1]
	if(current_turf == next_step)
		root.path.Cut(1, 2)
		if(!length(root.path))
			user.clear_ai_path()
			return NODE_SUCCESS
		next_step = root.path[1]
	root.advance_next_move_tick()
	if(get_dist(user, next_step) > 1)
		user.clear_ai_path()
		step_failed(user, root)
		return NODE_FAILURE
	if(step(user, get_dir(user, next_step)))
		root.path_failures = 0
		var/turf/landed = get_turf(user)
		if(landed.z == current_turf.z && landed.x != current_turf.x && landed.y != current_turf.y)
			root.next_move_tick += root.next_move_delay
			user.set_glide_size(DELAY_TO_GLIDE_SIZE(root.next_move_delay * 2))
		return NODE_SUCCESS
	if(root.can_climb_structures && world.time >= root.next_climb && climb(user, next_step, current_turf))
		root.next_climb = world.time + AI_CLIMB_INTERVAL
	step_failed(user, root)
	return NODE_FAILURE

/bt_action/process_movement/proc/step_failed(mob/living/user, datum/behavior_tree/node/parallel/root/root)
	root.path_failures++
	if(root.path_failures < AI_MAX_PATH_FAILURES)
		return
	root.path_failures = 0
	root.cancel_actions()

/bt_action/process_movement/proc/climb(mob/living/user, turf/next_step, turf/current_turf)
	for(var/turf/climb_turf as anything in list(next_step, current_turf))
		for(var/obj/structure/climbed in climb_turf)
			if(climbed.climbable)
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
