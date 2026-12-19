#define BT_SPACING_NONE 0
#define BT_SPACING_PURSUE 1
#define BT_SPACING_STEP 2
#define BT_SPACING_CIRCLE 3

#define BT_LURKER_RANGED 1
#define BT_LURKER_COCOON 2

/proc/bt_combat_queue_for(mob/living/user)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/datum/bt_combat_queue/queue = root.blackboard[AIBLK_COMBAT_QUEUE]
	if(!queue || queue.root != root)
		queue = new /datum/bt_combat_queue(user, root)
		root.blackboard[AIBLK_COMBAT_QUEUE] = queue
	return queue

/proc/bt_combat_cancel(datum/behavior_tree/node/parallel/root/root)
	var/datum/bt_combat_queue/queue = root?.blackboard?[AIBLK_COMBAT_QUEUE]
	if(istype(queue))
		queue.cancel_all()

/proc/bt_engaged(mob/living/user, bt_action/action)
	var/datum/behavior_tree/node/action/running = user.ai_root?.running_node
	return istype(running) && running.my_action == action

/datum/bt_combat_queue
	var/mob/living/owner
	var/datum/behavior_tree/node/parallel/root/root
	var/list/entries = list()
	var/datum/behavior_tree/node/decorator/service/target_scan/scan
	var/scan_planned_pass = 0
	var/scan_queued_at = 0
	var/seen_gate_pass = 0
	var/holding = FALSE

/datum/bt_combat_queue/New(mob/living/new_owner, datum/behavior_tree/node/parallel/root/new_root)
	. = ..()
	owner = new_owner
	root = new_root

/datum/bt_combat_queue/Destroy()
	STOP_PROCESSING(SSai_queues, src)
	release_hold()
	for(var/bt_action/queued/entry as anything in entries)
		entry.active = FALSE
	entries.len = 0
	scan = null
	owner = null
	root = null
	return ..()

/datum/bt_combat_queue/proc/add(bt_action/queued/entry)
	entries += entry
	START_PROCESSING(SSai_queues, src)

/datum/bt_combat_queue/proc/queue_scan(datum/behavior_tree/node/decorator/service/target_scan/new_scan)
	scan_planned_pass = root.think_pass
	if(scan != new_scan)
		scan = new_scan
		scan_queued_at = world.time
	START_PROCESSING(SSai_queues, src)
	update_hold()

/datum/bt_combat_queue/proc/cancel_all()
	for(var/index = length(entries), index >= 1, index--)
		if(index > length(entries))
			continue
		var/bt_action/queued/entry = entries[index]
		entry.finish(owner, root.blackboard, FALSE)
	scan = null
	update_hold()

/datum/bt_combat_queue/process(delta_time)
	if(QDELETED(owner) || QDELETED(root) || owner.ai_root != root)
		qdel(src)
		return PROCESS_KILL
	var/list/blackboard = root.blackboard
	var/real_pass = 0
	var/datum/behavior_tree/node/sequence/main/main_sequence = root.main_node
	var/datum/behavior_tree/node/action/gate = main_sequence.my_nodes[1]
	if(gate.reached_pass != seen_gate_pass)
		seen_gate_pass = gate.reached_pass
		if(gate.node_state == NODE_SUCCESS)
			real_pass = gate.reached_pass
	if(owner.stat < UNCONSCIOUS && root.ai_status == AI_STATUS_ON)
		run_tick(blackboard)
	if(real_pass)
		drop_unplanned(real_pass, blackboard)
	update_hold()
	if(!length(entries) && !scan)
		release_hold()
		return PROCESS_KILL

/datum/bt_combat_queue/proc/run_tick(list/blackboard)
	if(holding)
		var/datum/behavior_tree/node/sequence/main/main_sequence = root.main_node
		var/datum/behavior_tree/node/decorator/service/aggro_scan/outer_scan = main_sequence.my_nodes[length(main_sequence.my_nodes)]
		if(istype(outer_scan) && outer_scan.service_tick(owner, blackboard))
			cancel_all()
			return
	if(base_melee_busy(blackboard))
		return
	if(scan && scan_queued_at < world.time && scan_tick(blackboard))
		return
	for(var/bt_action/queued/entry as anything in entries)
		if(entry.queued_at >= world.time)
			continue
		if(entry.queued_tick(owner, root, blackboard))
			return

/datum/bt_combat_queue/proc/base_melee_busy(list/blackboard)
	if(blackboard[AIBLK_SWING_AT])
		return TRUE
	var/datum/behavior_tree/node/action/running = root.running_node
	if(!istype(running) || !istype(running.my_action, /bt_action/melee) || owner.doing)
		return FALSE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		return FALSE
	return get_dist(owner, current_target) <= 1 && owner.CanReach(current_target) && (blackboard[AIBLK_MELEE_READY_AT] || 0) <= world.time

/datum/bt_combat_queue/proc/scan_tick(list/blackboard)
	if((blackboard[AIBLK_TARGET_SCAN_READY_AT] || 0) > world.time)
		return FALSE
	if(owner.doing)
		return TRUE
	var/datum/behavior_tree/node/decorator/service/target_scan/performing = scan
	scan = null
	blackboard[AIBLK_TARGET_SCAN_READY_AT] = world.time + 2 SECONDS
	blackboard[AIBLK_SCANNED] = TRUE
	if(performing.find_target(owner, root, blackboard) && !QDELETED(owner))
		root.cancel_actions()
		cancel_all()
		performing.found_target(owner, root)
	return TRUE

/datum/bt_combat_queue/proc/drop_unplanned(real_pass, list/blackboard)
	for(var/index = length(entries), index >= 1, index--)
		if(index > length(entries))
			continue
		var/bt_action/queued/entry = entries[index]
		if(entry.planned_pass != real_pass)
			entry.finish(owner, blackboard, FALSE)
	if(scan && scan_planned_pass != real_pass)
		scan = null

/datum/bt_combat_queue/proc/update_hold()
	var/hold = !isnull(scan)
	if(!hold)
		for(var/bt_action/queued/entry as anything in entries)
			if(entry.holds_planning())
				hold = TRUE
				break
	if(hold)
		holding = TRUE
		root.next_think_tick = world.time + 1 HOURS
		return
	release_hold()

/datum/bt_combat_queue/proc/release_hold()
	if(!holding)
		return
	holding = FALSE
	if(!QDELETED(root))
		root.next_think_tick = next_think_pass(world.time)

/bt_action/queued
	var/planned_pass = 0
	var/queued_at = 0
	var/active = FALSE

/bt_action/queued/proc/enqueue(mob/living/user)
	planned_pass = user.ai_root.think_pass
	if(active)
		return FALSE
	active = TRUE
	queued_at = world.time
	var/datum/bt_combat_queue/queue = bt_combat_queue_for(user)
	queue.add(src)
	queue.update_hold()
	return TRUE

/bt_action/queued/proc/finish(mob/living/user, list/blackboard, succeeded)
	if(!active)
		return
	active = FALSE
	var/datum/bt_combat_queue/queue = blackboard[AIBLK_COMBAT_QUEUE]
	if(istype(queue))
		queue.entries -= src
	finished(user, blackboard, succeeded)

/bt_action/queued/proc/finished(mob/living/user, list/blackboard, succeeded)
	return

/bt_action/queued/proc/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	return FALSE

/bt_action/queued/proc/holds_planning()
	return FALSE

/bt_action/queued/abort(mob/living/user, list/blackboard)
	finish(user, blackboard, FALSE)

/bt_action/queued/proc/still_running(mob/living/user)
	return active ? NODE_RUNNING : NODE_SUCCESS

/datum/behavior_tree/node/decorator/service/target_scan
	interval = 0
	var/vision_range = 9
	var/find_targets_above = TRUE

/datum/behavior_tree/node/decorator/service/target_scan/closest

/datum/behavior_tree/node/decorator/service/target_scan/rat
	vision_range = 2

/datum/behavior_tree/node/decorator/service/target_scan/mimic
	vision_range = 1

/datum/behavior_tree/node/decorator/service/target_scan/evaluate(mob/living/npc, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = npc.ai_root
	root.refresh_target_memory()
	root.note_queued_behavior((blackboard[AIBLK_TARGET_SCAN_READY_AT] || 0) <= world.time)
	var/datum/bt_combat_queue/queue = bt_combat_queue_for(npc)
	queue.queue_scan(src)
	return child.evaluate(npc, target, blackboard)

/datum/behavior_tree/node/decorator/service/target_scan/service_tick(mob/living/npc, list/blackboard)
	return FALSE

/datum/behavior_tree/node/decorator/service/target_scan/proc/found_target(mob/living/npc, datum/behavior_tree/node/parallel/root/root)
	return

/datum/behavior_tree/node/decorator/service/target_scan/mimic/found_target(mob/living/npc, datum/behavior_tree/node/parallel/root/root)
	root.cancel_actions()
	bt_combat_cancel(root)
	var/mob/living/simple_animal/hostile/retaliate/rogue/mimic/mimic_pawn = npc
	if(istype(mimic_pawn))
		mimic_pawn.undisguise()

/datum/behavior_tree/node/decorator/service/target_scan/proc/find_target(mob/living/npc, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(npc.pet_passive || root.ordered_target)
		return FALSE
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!targetting_datum)
		CRASH("No target datum was supplied in the blackboard for [npc]")
	var/atom/held_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(targetting_datum.can_attack(npc, held_target) && root.target_tracked(held_target))
		return FALSE
	root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
	var/list/potential_targets = viewers(vision_range, npc) - npc
	var/list/targets_from_above
	if(find_targets_above)
		var/turf/turf_above = GET_TURF_ABOVE(get_turf(npc))
		if(turf_above && istransparentturf(turf_above))
			var/list/above_targets = viewers(vision_range, turf_above) - npc
			if(length(above_targets))
				targets_from_above = above_targets
				potential_targets |= above_targets
	if(!length(potential_targets))
		return FALSE
	var/list/filtered_targets = list()
	var/low_hp = (npc.health <= npc.maxHealth * 0.5)
	for(var/atom/potential_target in potential_targets)
		if(targetting_datum.can_attack(npc, potential_target))
			filtered_targets += potential_target
	for(var/mob/living/living_target in filtered_targets)
		if(living_target.stat == DEAD)
			filtered_targets -= living_target
			continue
		if(HAS_TRAIT(living_target, TRAIT_RUN_FOR_IT))
			filtered_targets -= living_target
			continue
		if(!npc.npc_notices(living_target))
			filtered_targets -= living_target
			continue
		if(!living_target.rogue_sneaking)
			continue
		if(targets_from_above && (living_target in targets_from_above))
			filtered_targets -= living_target
			continue
		if(!npc.npc_detect_sneak(living_target, low_hp ? 30 : 0))
			filtered_targets -= living_target
	if(!length(filtered_targets))
		return FALSE
	var/atom/chosen_target = pick_final_target(npc, filtered_targets)
	root.note_sighting(chosen_target)
	root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, chosen_target)
	var/atom/hiding_location = targetting_datum.find_hidden_mobs(npc, chosen_target)
	if(hiding_location)
		root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, hiding_location)
	return TRUE

/datum/behavior_tree/node/decorator/service/target_scan/proc/pick_final_target(mob/living/npc, list/filtered_targets)
	return pick(filtered_targets)

/datum/behavior_tree/node/decorator/service/target_scan/closest/pick_final_target(mob/living/npc, list/filtered_targets)
	return get_closest_atom(/atom, filtered_targets, get_turf(npc))

/datum/behavior_tree/node/action/ability
	my_action = /bt_action/queued/ability

/datum/behavior_tree/node/action/ability/continue_planning
	my_action = /bt_action/queued/ability/continue_planning

/bt_action/queued/ability
	interruptible = FALSE
	var/finish_planning = TRUE
	var/ability_cooldown = 5 SECONDS
	var/ready_at = 0
	var/casting = FALSE

/bt_action/queued/ability/continue_planning
	interruptible = TRUE
	finish_planning = FALSE

/bt_action/queued/ability/holds_planning()
	return TRUE

/bt_action/queued/ability/evaluate(mob/living/user, atom/target, list/blackboard)
	if(bt_engaged(user, src))
		return still_running(user)
	if(active)
		planned_pass = user.ai_root.think_pass
		return finish_planning ? NODE_RUNNING : NODE_FAILURE
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		return NODE_FAILURE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target) || !length(user.actions))
		return NODE_FAILURE
	var/list/candidates = list()
	for(var/datum/action/cooldown/special in user.actions)
		if(!special.IsAvailable() || !special.can_use(current_target))
			continue
		if(!prob(special.npc_use_chance(current_target)))
			continue
		candidates += special
	if(!length(candidates))
		return NODE_FAILURE
	if(length(candidates) > 1)
		candidates -= blackboard[AIBLK_CHOSEN_ACTION]
	user.ai_root.set_blackboard_key(AIBLK_CHOSEN_ACTION, pick(candidates))
	enqueue(user)
	return finish_planning ? NODE_RUNNING : NODE_FAILURE

/bt_action/queued/ability/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(casting)
		return TRUE
	if(ready_at > world.time)
		return FALSE
	if(user.doing)
		return TRUE
	casting = TRUE
	INVOKE_ASYNC(src, PROC_REF(perform_ability), user)
	return TRUE

/bt_action/queued/ability/proc/perform_ability(mob/living/user)
	var/list/blackboard = user.ai_root.blackboard
	var/datum/action/cooldown/ability = blackboard[AIBLK_CHOSEN_ACTION]
	var/mob/living/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!QDELETED(ability) && !QDELETED(current_target))
		user.face_atom(current_target)
		ability.set_ai_aim_lock(get_turf(current_target))
		if(ability.Trigger(target = current_target) && !QDELETED(user) && user.ai_root)
			var/commit = ability.ai_commit_time()
			if(commit > 0)
				user.ai_root.set_blackboard_key(AIBLK_ABILITY_COMMITTED_UNTIL, world.time + commit)
	casting = FALSE
	ready_at = world.time + ability_cooldown
	if(QDELETED(user) || !user.ai_root)
		return
	finish(user, user.ai_root.blackboard, TRUE)

/bt_action/queued/ability/finished(mob/living/user, list/blackboard, succeeded)
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!isnull(current_target) && QDELETED(current_target))
		user.ai_root?.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)

/proc/bt_circle_target(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, minimum_distance)
	root.advance_next_move_tick()
	if(get_dist(user, current_target) < minimum_distance)
		var/turf/give_ground = get_step_away(user, current_target)
		if(give_ground && !give_ground.is_blocked_turf(exclude_mobs = TRUE))
			user.Move(give_ground, get_dir(user, give_ground))
			user.face_atom(current_target)
			return
	user.combat_sidestep(current_target)

/datum/behavior_tree/node/action/spacing
	my_action = /bt_action/queued/spacing

/datum/behavior_tree/node/action/spacing/melee
	my_action = /bt_action/queued/spacing/melee

/datum/behavior_tree/node/action/spacing/ranged
	my_action = /bt_action/queued/spacing/ranged

/datum/behavior_tree/node/action/spacing/circling_melee
	my_action = /bt_action/queued/spacing/circling_melee

/bt_action/queued/spacing
	var/minimum_distance = 1
	var/maximum_distance = 4
	var/view_distance = 8
	var/need_los = FALSE
	var/circles = FALSE
	var/mode = BT_SPACING_NONE
	var/atom/goal
	var/pursue_range = 0
	var/circle_distance = 0

/bt_action/queued/spacing/melee
	minimum_distance = 2
	maximum_distance = 2

/bt_action/queued/spacing/ranged
	minimum_distance = 3
	maximum_distance = 6
	need_los = TRUE

/bt_action/queued/spacing/circling_melee
	minimum_distance = 2
	maximum_distance = 2
	circles = TRUE

/bt_action/queued/spacing/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		return NODE_FAILURE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(current_target))
		return NODE_FAILURE
	if(need_los && !can_see(user, current_target, view_distance))
		if(current_target == user.ai_root.ordered_target)
			plan(user, BT_SPACING_PURSUE, current_target, minimum_distance)
		return NODE_FAILURE
	var/range = get_dist(user, current_target)
	var/attack_ready = ready_to_attack(user)
	if(world.time < blackboard[AIBLK_ABILITY_COMMITTED_UNTIL])
		plan(user, BT_SPACING_PURSUE, current_target, minimum_distance)
		return NODE_FAILURE
	if(range < minimum_distance || !attack_ready)
		plan(user, circles ? BT_SPACING_CIRCLE : BT_SPACING_STEP, current_target, minimum_distance)
		return NODE_FAILURE
	if(!(need_los || user.Adjacent(current_target) || user.CanReach(current_target)))
		minimum_distance = 1
	plan(user, BT_SPACING_PURSUE, current_target, minimum_distance)
	return NODE_FAILURE

/bt_action/queued/spacing/proc/ready_to_attack(mob/living/user)
	return user.next_move < world.time

/bt_action/queued/spacing/ranged/ready_to_attack(mob/living/user)
	for(var/datum/action/cooldown/special in user.actions)
		if(special.npc_max_range > 1 && special.IsAvailable())
			return TRUE
	return FALSE

/bt_action/queued/spacing/proc/plan(mob/living/user, new_mode, atom/current_target, distance)
	if(active && mode == new_mode)
		planned_pass = user.ai_root.think_pass
		return
	if(active)
		finish(user, user.ai_root.blackboard, FALSE)
	switch(new_mode)
		if(BT_SPACING_PURSUE)
			if(get_dist(user, current_target) <= distance)
				return
			goal = current_target
			pursue_range = distance
		if(BT_SPACING_STEP)
			user.face_atom(current_target)
			var/turf/next_step = get_step_away(user, current_target)
			if(isnull(next_step) || next_step.is_blocked_turf(exclude_mobs = TRUE))
				var/list/all_dirs = GLOB.alldirs.Copy()
				all_dirs -= get_dir(user, next_step)
				all_dirs -= get_dir(user, current_target)
				shuffle_inplace(all_dirs)
				next_step = null
				for(var/dir in all_dirs)
					var/turf/candidate = get_step(user, dir)
					if(!isnull(candidate) && !candidate.is_blocked_turf(exclude_mobs = TRUE))
						next_step = candidate
						break
				if(!next_step)
					return
			goal = next_step
		if(BT_SPACING_CIRCLE)
			circle_distance = distance
	mode = new_mode
	enqueue(user)

/bt_action/queued/spacing/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	switch(mode)
		if(BT_SPACING_PURSUE)
			return pursue_tick(user, root, blackboard)
		if(BT_SPACING_STEP)
			return step_tick(user, root, blackboard)
		if(BT_SPACING_CIRCLE)
			return circle_tick(user, root, blackboard)
	return FALSE

/bt_action/queued/spacing/proc/pursue_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(QDELETED(goal))
		finish(user, blackboard, FALSE)
		return TRUE
	if(root.movement_upkeep(goal) || get_dist(user, goal) <= 1)
		if(root.move_destination == goal)
			user.clear_ai_path()
	else if(root.move_destination != goal || !length(root.path))
		user.set_ai_path_to(goal)
	if(user.doing)
		return TRUE
	if(get_dist(user, goal) <= pursue_range)
		finish(user, blackboard, TRUE)
	return TRUE

/bt_action/queued/spacing/proc/step_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(QDELETED(goal))
		finish(user, blackboard, FALSE)
		return TRUE
	if(root.movement_upkeep(goal) || get_turf(user) == goal)
		if(root.move_destination == goal)
			user.clear_ai_path()
		if(!user.doing)
			finish(user, blackboard, TRUE)
		return TRUE
	if(root.move_destination != goal || !length(root.path))
		if(get_dist(user, goal) <= 1)
			root.path = list(goal)
			root.move_destination = goal
		else
			user.set_ai_path_to(goal)
	return FALSE

/bt_action/queued/spacing/proc/circle_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(user.doing)
		return TRUE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		finish(user, blackboard, FALSE)
		return TRUE
	if(world.time < root.next_move_tick)
		return TRUE
	bt_circle_target(user, root, current_target, circle_distance)
	finish(user, blackboard, TRUE)
	return TRUE

/bt_action/queued/spacing/finished(mob/living/user, list/blackboard, succeeded)
	if((mode == BT_SPACING_PURSUE || mode == BT_SPACING_STEP) && goal && user.ai_root?.move_destination == goal)
		user.clear_ai_path()
	mode = BT_SPACING_NONE
	goal = null

/datum/behavior_tree/node/action/melee/static
	my_action = /bt_action/queued/static_melee

/bt_action/queued/static_melee
	var/ready_at = 0
	var/swinging = FALSE
	var/turf/swing_turf

/bt_action/queued/static_melee/evaluate(mob/living/user, atom/target, list/blackboard)
	if(bt_engaged(user, src))
		return still_running(user)
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(blackboard[AIBLK_TARGET_UNTHOUGHT] || QDELETED(current_target))
		return NODE_FAILURE
	if(!blackboard[AIBLK_TARGETTING_DATUM])
		CRASH("No target datum was supplied in the blackboard for [user]")
	enqueue(user)
	return NODE_RUNNING

/bt_action/queued/static_melee/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(swinging)
		return TRUE
	if(ready_at > world.time)
		return FALSE
	if(user.doing)
		return TRUE
	var/reaction_time = user.npc_reaction_time()
	if(world.time + reaction_time < user.next_move)
		return TRUE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target))
		ready_at = world.time + 0.2 SECONDS
		finish(user, blackboard, FALSE)
		return TRUE
	root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, targetting_datum.find_hidden_mobs(user, current_target))
	user.face_atom(current_target)
	if(length(user.possible_a_intents))
		user.a_intent = pick(user.possible_a_intents)
	swing_turf = get_turf(current_target)
	swinging = TRUE
	INVOKE_ASYNC(src, PROC_REF(timed_swing), user, current_target, reaction_time)
	return TRUE

/bt_action/queued/static_melee/proc/timed_swing(mob/living/user, atom/current_target, reaction_time)
	sleep(reaction_time)
	swinging = FALSE
	ready_at = world.time + 0.2 SECONDS
	if(QDELETED(user) || !user.ai_root || QDELETED(current_target))
		return
	var/list/blackboard = user.ai_root.blackboard
	var/atom/swing_at = user.pick_swing_target(current_target, swing_turf, blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION])
	if(!swing_at || !user.claim_pack_swing(current_target))
		return
	user.ClickOn(swing_at, list())
	if(QDELETED(user) || !user.ai_root)
		return
	blackboard[AIBLK_SWINGS_SINCE_CIRCLING] = (blackboard[AIBLK_SWINGS_SINCE_CIRCLING] || 0) + 1
	ready_at = world.time + 0.2 SECONDS

/bt_action/queued/static_melee/finished(mob/living/user, list/blackboard, succeeded)
	if(!succeeded)
		user.ai_root?.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)

/datum/behavior_tree/node/action/melee/opportunistic
	my_action = /bt_action/queued/opportunistic_melee

/datum/behavior_tree/node/action/melee/opportunistic/event_loc
	my_action = /bt_action/queued/opportunistic_melee/event_loc

/bt_action/queued/opportunistic_melee
	var/travel_key
	var/ready_at = 0
	var/swinging = FALSE
	var/turf/swing_turf

/bt_action/queued/opportunistic_melee/event_loc
	travel_key = AIBLK_TRAVEL_DESTINATION

/bt_action/queued/opportunistic_melee/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		return NODE_FAILURE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target) || !user.Adjacent(current_target) || LAZYLEN(user.do_afters))
		return NODE_FAILURE
	if(travel_key && blackboard[travel_key])
		user.ai_root.clear_blackboard_key(travel_key)
	if(!blackboard[AIBLK_TARGETTING_DATUM])
		CRASH("No target datum was supplied in the blackboard for [user]")
	enqueue(user)
	return NODE_FAILURE

/bt_action/queued/opportunistic_melee/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(swinging)
		return TRUE
	if(ready_at > world.time)
		return FALSE
	if(user.doing)
		return TRUE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!user.CanReach(current_target))
		finish(user, blackboard, TRUE)
		return TRUE
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target))
		ready_at = world.time + 0.2 SECONDS
		finish(user, blackboard, FALSE)
		return TRUE
	var/atom/hiding_location = targetting_datum.find_hidden_mobs(user, current_target)
	root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, hiding_location)
	if(current_target == user)
		ready_at = world.time + 0.2 SECONDS
		finish(user, blackboard, FALSE)
		return TRUE
	user.face_atom(current_target)
	var/forced_zone = blackboard[AIBLK_FORCED_ATTACK_ZONE]
	if(forced_zone)
		user.zone_selected = forced_zone
	if(!length(user.possible_a_intents))
		ready_at = world.time + 0.2 SECONDS
		finish(user, blackboard, FALSE)
		return TRUE
	user.a_intent = pick(user.possible_a_intents)
	swing_turf = get_turf(current_target)
	swinging = TRUE
	INVOKE_ASYNC(src, PROC_REF(timed_swing), user, current_target, hiding_location)
	return TRUE

/bt_action/queued/opportunistic_melee/proc/timed_swing(mob/living/user, atom/current_target, atom/hiding_location)
	sleep(user.npc_reaction_time())
	swinging = FALSE
	ready_at = world.time + 0.2 SECONDS
	if(QDELETED(user) || !user.ai_root)
		return
	var/list/blackboard = user.ai_root.blackboard
	var/atom/swing_at = QDELETED(current_target) ? null : user.pick_swing_target(current_target, swing_turf, hiding_location)
	if(!swing_at)
		finish(user, blackboard, FALSE)
		return
	if(world.time < user.next_move || user.claim_pack_swing(current_target))
		user.ClickOn(swing_at, list())
	ready_at = world.time + 0.2 SECONDS
	if(!QDELETED(user) && user.ai_root)
		finish(user, user.ai_root.blackboard, TRUE)

/bt_action/queued/opportunistic_melee/finished(mob/living/user, list/blackboard, succeeded)
	if(!succeeded && !blackboard[AIBLK_HIGHEST_THREAT_MOB])
		user.ai_root?.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)

/datum/behavior_tree/node/action/ranged
	my_action = /bt_action/queued/ranged

/datum/behavior_tree/node/action/ranged/opportunistic
	my_action = /bt_action/queued/ranged/opportunistic

/datum/behavior_tree/node/action/ranged/opportunistic/mirespider_lurker
	my_action = /bt_action/queued/ranged/opportunistic/mirespider_lurker

/bt_action/queued/ranged
	interruptible = FALSE
	var/attack_cooldown = 0.6 SECONDS
	var/ready_at = 0
	var/firing = FALSE

/bt_action/queued/ranged/holds_planning()
	return TRUE

/bt_action/queued/ranged/evaluate(mob/living/user, atom/target, list/blackboard)
	if(bt_engaged(user, src))
		return still_running(user)
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(blackboard[AIBLK_TARGET_UNTHOUGHT] || QDELETED(current_target))
		return NODE_FAILURE
	enqueue(user)
	return NODE_RUNNING

/bt_action/queued/ranged/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(firing)
		return TRUE
	if(ready_at > world.time)
		return FALSE
	if(user.doing)
		return TRUE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target) || current_target == user || !user.npc_perceives(current_target, user.ai_root.sight_range()))
		ready_at = world.time + attack_cooldown
		finish(user, blackboard, FALSE)
		return TRUE
	var/atom/hiding_location = targetting_datum.find_hidden_mobs(user, current_target)
	root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, hiding_location)
	user.face_atom(current_target)
	fire(user, hiding_location || current_target, FALSE)
	return TRUE

/bt_action/queued/ranged/proc/fire(mob/living/user, atom/shoot_at, finishes)
	firing = TRUE
	INVOKE_ASYNC(src, PROC_REF(ranged_attack), user, shoot_at, finishes)

/bt_action/queued/ranged/proc/ranged_attack(mob/living/user, atom/shoot_at, finishes)
	user.RangedAttack(shoot_at)
	firing = FALSE
	ready_at = world.time + attack_cooldown
	if(finishes && !QDELETED(user) && user.ai_root)
		finish(user, user.ai_root.blackboard, TRUE)

/bt_action/queued/ranged/finished(mob/living/user, list/blackboard, succeeded)
	if(!succeeded)
		user.ai_root?.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)

/bt_action/queued/ranged/opportunistic
	interruptible = TRUE
	attack_cooldown = 0.4 SECONDS

/bt_action/queued/ranged/opportunistic/holds_planning()
	return FALSE

/bt_action/queued/ranged/opportunistic/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		return NODE_FAILURE
	if(!opportunity(user, blackboard))
		return NODE_FAILURE
	enqueue(user)
	return NODE_FAILURE

/bt_action/queued/ranged/opportunistic/proc/opportunity(mob/living/user, list/blackboard)
	var/mob/living/simple_animal/hostile/hostile_pawn = user
	if(!istype(hostile_pawn) || !hostile_pawn.ranged || hostile_pawn.ranged_cooldown > world.time)
		return FALSE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	return !QDELETED(current_target) && !user.Adjacent(current_target)

/bt_action/queued/ranged/opportunistic/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(firing)
		return TRUE
	if(ready_at > world.time)
		return FALSE
	if(user.doing)
		return TRUE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!istype(user, /mob/living/simple_animal/hostile) || QDELETED(current_target) || current_target == user || !targetting_datum?.can_attack(user, current_target) || !user.npc_perceives(current_target, user.ai_root.sight_range()))
		ready_at = world.time + attack_cooldown
		finish(user, blackboard, FALSE)
		return TRUE
	user.face_atom(current_target)
	fire(user, current_target, TRUE)
	return TRUE

/bt_action/queued/ranged/opportunistic/finished(mob/living/user, list/blackboard, succeeded)
	return

/bt_action/queued/ranged/opportunistic/mirespider_lurker
	interruptible = FALSE
	var/lurker_mode = BT_LURKER_RANGED
	var/cocoon_ready_at = 0
	var/spinning = FALSE

/bt_action/queued/ranged/opportunistic/mirespider_lurker/holds_planning()
	return lurker_mode == BT_LURKER_COCOON

/bt_action/queued/ranged/opportunistic/mirespider_lurker/evaluate(mob/living/user, atom/target, list/blackboard)
	if(bt_engaged(user, src))
		return still_running(user)
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		return NODE_FAILURE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		return NODE_FAILURE
	if(isliving(current_target))
		var/mob/living/living_target = current_target
		if(living_target.stat || living_target.getBruteLoss() > 500)
			user.ai_root.set_blackboard_key(AIBLK_BASIC_MOB_COCOON_TARGET, living_target)
			if(active && lurker_mode != BT_LURKER_COCOON)
				finish(user, blackboard, FALSE)
			lurker_mode = BT_LURKER_COCOON
			enqueue(user)
			return NODE_RUNNING
	var/mob/living/simple_animal/hostile/rogue/mirespider_lurker/lurker = user
	if(istype(lurker))
		lurker.clear_followers_if_any()
	if(!opportunity(user, blackboard))
		return NODE_FAILURE
	if(active && lurker_mode != BT_LURKER_RANGED)
		finish(user, blackboard, FALSE)
	lurker_mode = BT_LURKER_RANGED
	enqueue(user)
	return NODE_FAILURE

/bt_action/queued/ranged/opportunistic/mirespider_lurker/queued_tick(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(lurker_mode == BT_LURKER_RANGED)
		return ..()
	var/mob/living/cocoon_target = blackboard[AIBLK_BASIC_MOB_COCOON_TARGET]
	if(QDELETED(cocoon_target) || !isliving(cocoon_target))
		finish(user, blackboard, FALSE)
		return TRUE
	if(root.movement_upkeep(cocoon_target) || (user.CanReach(cocoon_target) && get_dist(user, cocoon_target) <= 1))
		if(root.move_destination == cocoon_target)
			user.clear_ai_path()
		if(cocoon_ready_at > world.time)
			return FALSE
		if(spinning || user.doing)
			return TRUE
		if(istype(cocoon_target.loc, /obj/structure/spider/cocoon))
			cocoon_ready_at = world.time + 1 SECONDS
			finish(user, blackboard, TRUE)
			return TRUE
		if(cocoon_target.stat)
			spinning = TRUE
			INVOKE_ASYNC(src, PROC_REF(spin_cocoon), user, cocoon_target)
			return TRUE
		cocoon_ready_at = world.time + 1 SECONDS
		return TRUE
	if(root.move_destination != cocoon_target || !length(root.path))
		user.set_ai_path_to(cocoon_target)
	return FALSE

/bt_action/queued/ranged/opportunistic/mirespider_lurker/proc/spin_cocoon(mob/living/user, mob/living/cocoon_target)
	var/succeeded = FALSE
	if(do_after(user, 5 SECONDS, FALSE, cocoon_target) && !QDELETED(cocoon_target))
		succeeded = TRUE
		if(!istype(cocoon_target.loc, /obj/structure/spider/cocoon))
			var/obj/structure/spider/cocoon/cocoon = new /obj/structure/spider/cocoon(get_turf(cocoon_target))
			cocoon_target.forceMove(cocoon)
			cocoon_target.apply_status_effect(/datum/status_effect/buff/healing/spider_cocoon, 0.25)
	spinning = FALSE
	cocoon_ready_at = world.time + 1 SECONDS
	if(succeeded && !QDELETED(user) && user.ai_root && lurker_mode == BT_LURKER_COCOON)
		finish(user, user.ai_root.blackboard, TRUE)

/bt_action/queued/ranged/opportunistic/mirespider_lurker/finished(mob/living/user, list/blackboard, succeeded)
	if(lurker_mode != BT_LURKER_COCOON)
		return
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(!root)
		return
	var/atom/cocoon_target = blackboard[AIBLK_BASIC_MOB_COCOON_TARGET]
	if(cocoon_target && root.move_destination == cocoon_target)
		user.clear_ai_path()
	root.clear_blackboard_key(AIBLK_BASIC_MOB_COCOON_TARGET)

#undef BT_SPACING_NONE
#undef BT_SPACING_PURSUE
#undef BT_SPACING_STEP
#undef BT_SPACING_CIRCLE
#undef BT_LURKER_RANGED
#undef BT_LURKER_COCOON
