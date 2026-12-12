// ==============================================================================
// MOB AI VARIABLES
// ==============================================================================

/mob
	var/datum/behavior_tree/node/parallel/root/ai_root
	var/bt_tree

// ==============================================================================
// AI HELPER PROCS FOR MOBS
// ==============================================================================

/mob/living/proc/RunAI()
	if(!ai_root || stat == DEAD)
		return FALSE
		
	var/datum/behavior_tree/node/parallel/root/root = ai_root
	root.run_started = world.time
	root.evaluate(src, root.target, root.blackboard)
	root.run_started = 0
	return TRUE
	
/*
/mob/living/proc/RunMovement()
	if(!ai_root || stat == DEAD)
		return FALSE
	
	return (ai_root.move_node.evaluate(src, ai_root.target, ai_root.blackboard) == NODE_SUCCESS)
*/

/mob/living/proc/clear_ai_path()
	if(!ai_root || !get_turf(src) || IsKnockdown() || IsParalyzed())
		return FALSE
	cancel_ai_path_request()
	ai_root.path = null
	ai_root.move_destination = null
	return FALSE

/mob/living/proc/submit_ai_path(atom/destination, turf/dest_turf, stop_short)
	var/request = nav_native_submit(src, dest_turf, 0, stop_short, src)
	if(!request)
		return FALSE
	cancel_ai_path_request()
	SSai.path_searches++
	ai_root.path_request_id = request
	ai_root.path_request_dest = destination
	ai_root.path_request_turf = dest_turf
	ai_root.path_request_stop = stop_short
	return TRUE

/mob/living/proc/cancel_ai_path_request()
	if(!ai_root?.path_request_id)
		return
	nav_native_cancel(ai_root.path_request_id)
	ai_root.path_request_id = 0
	ai_root.path_request_dest = null
	ai_root.path_request_turf = null

/mob/living/proc/collect_ai_path()
	var/datum/behavior_tree/node/parallel/root/root = ai_root
	var/raw = nav_native_poll(root.path_request_id)
	if(isnum(raw))
		return FALSE
	var/atom/destination = root.path_request_dest
	var/turf/dest_turf = root.path_request_turf
	var/stop_short = root.path_request_stop
	root.path_request_id = 0
	root.path_request_dest = null
	root.path_request_turf = null
	var/list/found = islist(raw) ? nav_native_steps(raw, src, dest_turf, stop_short, stop_short, 0, null) : null
	if(!length(found) || QDELETED(destination))
		root.path_request_refused = dest_turf
		return FALSE
	SSnav.paths_served++
	SSnav.paths_async++
	root.path = found
	root.path_goal_turf = dest_turf
	root.move_destination = destination
	ai_claim_path_end(found)
	if(root.blackboard)
		root.blackboard -= AIBLK_FAILED_PATH_DEST
		root.blackboard -= AIBLK_FAILED_PATH_TIME
	return TRUE

/mob/living/proc/set_ai_path_to(atom/destination)
	if(!destination)
		return clear_ai_path()
	if(!ai_root)
		return FALSE

	// Null safety - can't path if we're not in the world
	if(!src || !get_turf(src))
		return FALSE

	// NPCs should not move while knocked down
	if(IsKnockdown() || IsParalyzed())
		return FALSE

	// Check if we recently failed to path to this destination (EARLY CHECK to avoid expensive operations)
	// Only apply cooldown for static destinations (turfs/objects), not moving targets (mobs)
	if(ai_root.blackboard && !ismob(destination))
		var/failed_path_dest = ai_root.blackboard[AIBLK_FAILED_PATH_DEST]
		var/failed_path_time = ai_root.blackboard[AIBLK_FAILED_PATH_TIME]
		if(failed_path_dest == destination && failed_path_time && world.time - failed_path_time < 2 SECONDS)
			// We recently failed to path here, don't spam pathfinding logic
			return FALSE
	if(ai_root.blackboard && ismob(destination))
		if(ai_root.blackboard[AIBLK_FAILED_PATH_DEST] == destination && ai_root.failed_path_turf == get_turf(destination) && world.time - ai_root.blackboard[AIBLK_FAILED_PATH_TIME] < 2 SECONDS)
			return FALSE

	// Don't repath if we are already going there and have a path
	if(ai_root.move_destination == destination && length(ai_root.path))
		// For moving targets (mobs), check if they've moved to a different turf
		if(ismob(destination) || isobj(destination))
			var/turf/path_end = ai_root.path[length(ai_root.path)]
			var/turf/dest_turf = get_turf(destination)
			// Null check - if destination is in null space now, clear path
			if(!dest_turf)
				ai_root.path = null
				ai_root.move_destination = null
				return FALSE
			if(path_end == dest_turf || ai_root.path_goal_turf == dest_turf)
				// Target hasn't moved, path is still valid
				return TRUE
			// Target has moved, fall through to recalculate path
		else
			// Static destination, path is still valid
			return TRUE

	if(ai_root.target && (ai_root.move_destination == ai_root.target || ai_root.move_destination == get_turf(ai_root.target)))
		if(get_dist(src, ai_root.target) <= 1)
			ai_root.path = null
			ai_root.move_destination = null
			return FALSE

	// For a 1 step path to static destinations, just set it directly for performance
	// For mob/obj targets, only skip pathfinding if we're already adjacent
	if(get_dist(src, destination) <= 1)
		var/turf/T = get_turf(destination)
		if(T && get_turf(src) != T)
			var/target = ai_root.target
			var/obj_target = ai_root.obj_target
			// Only the brain's own target is a moving goal; any other destination is a tile to step onto, even beside the target.
			if(destination != target && destination != obj_target)
				// Static destination - create simple 1-step path
				var/has_dense_object = FALSE
				for(var/atom/A in T)
					if(A.density)
						has_dense_object = TRUE
						break

				if(!T.density && !has_dense_object && T.CanPass(src, T))
					ai_root.path = list(T)
					ai_root.move_destination = T
					SSai.claim_turf(T, src)
					return TRUE
			else
				// Moving target - only skip pathfinding if already adjacent
				if(target && Adjacent(ai_root.target) || obj_target && Adjacent(ai_root.obj_target))
					ai_root.path = null
					ai_root.move_destination = null
					return FALSE
				// Not adjacent but distance 1 (e.g., diagonal) - fall through to A_Star

		// Can't reach destination
		else
			ai_root.path = null
			ai_root.move_destination = null
			return FALSE

	var/turf/start_turf = get_turf(src)
	var/turf/dest_turf = get_turf(destination)

	// Null safety - if either turf is invalid, we can't path
	if(!start_turf || !dest_turf)
		ai_root.path = null
		ai_root.move_destination = null
		return FALSE
	var/stop_short = isturf(destination) ? 0 : 1
	if(ai_root.path_request_id && ai_root.path_request_turf == dest_turf)
		return TRUE
	if(start_turf.z == dest_turf.z && get_dist(start_turf, dest_turf) > BT_PATH_SYNC_RANGE && ai_root.path_request_refused != dest_turf && submit_ai_path(destination, dest_turf, stop_short))
		return TRUE
	ai_root.path_request_refused = null
	ai_root.path = bt_find_path(start_turf, dest_turf, stop_short)
	ai_root.path_goal_turf = length(ai_root.path) ? dest_turf : null

	if(length(ai_root.path) > 0)
		ai_root.move_destination = destination
		ai_claim_path_end(ai_root.path)
		// Clear failed path tracking since we succeeded
		if(ai_root.blackboard)
			ai_root.blackboard -= AIBLK_FAILED_PATH_DEST
			ai_root.blackboard -= AIBLK_FAILED_PATH_TIME
		return TRUE
	else if(ai_root.pending_path_searching)
		ai_root.move_destination = null
		ai_root.path = null
		return FALSE
	else
		// Path failed - remember this failure to prevent spam repathing
		if(ai_root.blackboard)
			ai_root.blackboard[AIBLK_FAILED_PATH_DEST] = destination
			ai_root.blackboard[AIBLK_FAILED_PATH_TIME] = world.time
		ai_root.failed_path_turf = dest_turf
		ai_root.move_destination = null
		ai_root.path = null
		return FALSE

// Check if mob can switch to a new target (respects delay to prevent thrashing)
/mob/living/proc/can_switch_target(atom/new_target, switch_delay = 2 SECONDS)
	if(!ai_root) return FALSE

	// If we have no current target, we can always switch
	if(!ai_root.target) return TRUE

	// If new target is same as current, no switch needed (return TRUE to allow reassignment)
	if(ai_root.target == new_target) return TRUE

	// Check last target switch time in blackboard
	var/last_switch = ai_root.blackboard[AIBLK_LAST_TARGET_SWITCH_TIME]
	if(!last_switch) return TRUE

	return (world.time - last_switch) >= switch_delay

// Record a target switch to enforce delay
/mob/living/proc/record_target_switch()
	if(ai_root)
		ai_root.blackboard[AIBLK_LAST_TARGET_SWITCH_TIME] = world.time

/mob/living/proc/bt_find_path(turf/start_turf, turf/dest_turf, stop_short = 0)
	if(start_turf.z != dest_turf.z)
		return null
	SSai.path_searches++
	if(ai_root?.sync_dispatch)
		return bt_find_path_without_sleeping(start_turf, dest_turf, stop_short)
	return bt_same_z_path(bt_path_to(src, dest_turf, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), BT_PATH_MAX_LENGTH, BT_PATH_MAX_LENGTH, stop_short, allow_multiz = FALSE, claimant = src), start_turf)

/mob/living/proc/bt_same_z_path(list/found, turf/start_turf)
	if(!length(found))
		return null
	for(var/turf/step as anything in found)
		if(step.z != start_turf.z)
			return null
	return found

/mob/living/proc/bt_find_path_without_sleeping(turf/start_turf, turf/dest_turf, stop_short)
	var/datum/behavior_tree/node/parallel/root/root = ai_root
	if(root.pending_path_goal == dest_turf && root.pending_path_start == start_turf)
		if(root.pending_path_searching)
			return null
		var/list/ready = root.pending_path_result
		root.clear_pending_path()
		return bt_same_z_path(ready, start_turf)
	var/list/native = nav_native_path(src, dest_turf, BT_PATH_MAX_LENGTH, BT_PATH_MAX_LENGTH, stop_short, null, claimant = src)
	if(islist(native))
		SSnav.paths_served++
		return bt_same_z_path(native, start_turf)
	if(SSnav?.native_paths)
		SSnav.paths_fallback++
	if(root.pending_path_searching)
		return null
	root.pending_path_goal = dest_turf
	root.pending_path_start = start_turf
	root.pending_path_searching = TRUE
	root.pending_path_result = null
	INVOKE_ASYNC(src, PROC_REF(bt_search_path_detached), root, start_turf, dest_turf, stop_short)
	if(root.pending_path_searching)
		return null
	var/list/finished = root.pending_path_result
	root.clear_pending_path()
	return bt_same_z_path(finished, start_turf)

/mob/living/proc/bt_search_path_detached(datum/behavior_tree/node/parallel/root/root, turf/start_turf, turf/dest_turf, stop_short)
	var/list/found = get_path_to(src, dest_turf, TYPE_PROC_REF(/turf, Heuristic_cardinal_3d), BT_PATH_MAX_LENGTH, BT_PATH_MAX_LENGTH, stop_short, allow_multiz = FALSE, claimant = src, avoid_turfs = bt_path_blockers(src, start_turf, dest_turf, BT_PATH_MAX_LENGTH))
	if(QDELETED(src) || ai_root != root || !root.pending_path_searching)
		return
	root.pending_path_result = found
	root.pending_path_searching = FALSE

/mob/living/proc/npc_reaction_time()
	return max(MELEE_NPC_REACTION_TIME_MIN, MELEE_NPC_REACTION_TIME_BASE - round((STAPER + STAINT) / MELEE_NPC_REACTION_PER_STAT_POINT))

/mob/living/proc/pick_swing_target(atom/target, turf/locked_turf, atom/hiding_target)
	var/swing_reach = used_intent?.reach || 1
	if(!CanReach(target, get_active_held_item()) && locked_turf && get_dist(src, locked_turf) > swing_reach)
		return null

	if(hiding_target)
		return hiding_target
	if(!locked_turf || get_dist(src, locked_turf) > swing_reach)
		return target

	if(get_turf(target) != locked_turf)
		if(AI_INT_SCALE_PROB(src, MELEE_NPC_TRACK_CEILING_CHANCE))
			AI_THINK(src, "WHIFF: target moved but we tracked - hit anyway")
			return target
		AI_THINK(src, "WHIFF: target stepped off [locked_turf], swinging at empty tile")
		return locked_turf

	if(AI_INT_SCALE_PROB(src, 100 - MELEE_NPC_WHIFF_FLOOR_CHANCE))
		return target

	var/list/nearby = list()
	for(var/turf/candidate in range(1, locked_turf))
		if(candidate == locked_turf || candidate.density)
			continue
		if(get_dist(src, candidate) > swing_reach)
			continue
		nearby += candidate
	if(!length(nearby))
		return target

	var/turf/sloppy = pick(nearby)
	AI_THINK(src, "WHIFF: sloppy swing, hit [sloppy] instead of target")
	return sloppy

/mob/living/proc/claim_pack_swing(atom/target)
	if(!isliving(target))
		return TRUE
	var/mob/living/victim = target
	if(world.time < victim.pack_swing_ready_at)
		return FALSE
	victim.pack_swing_ready_at = world.time + PACK_SWING_SPACING
	return TRUE

/proc/alert_ai_visibility_change(atom/source, range = 7)
	for(var/mob/living/L in view(range, source))
		L.ai_nudge_scan()

/mob/living/proc/ai_nudge_scan()
	ai_root?.nudge_scan_ready()
