
/datum/behavior_tree/node/proc/possess_pawn(mob/living/owner)
	return

/datum/behavior_tree/node/proc/unpossess_pawn(mob/living/owner)
	return

/// Runs before the target scan
/datum/behavior_tree/node/proc/before_scan(mob/living/owner, list/blackboard)
	return

/datum/behavior_tree/node/proc/scan_blocked(mob/living/owner, list/blackboard)
	return FALSE

/datum/behavior_tree/node/selector/human_npc_tree
	parent_type = /datum/behavior_tree/node/decorator/service/aggro_scan
	child = /datum/behavior_tree/node/selector/human_npc_logic
	sync_dispatch = TRUE
	movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree/human
	interesting_dist = AI_DEFAULT_INTERESTING_DIST
	max_target_distance = 13
	var/archer = FALSE
	initial_blackboard = alist(
		AIBLK_WEAPON_TYPE = /obj/item/rogueweapon,
		AIBLK_ARMOR_CLASS = 2,
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_PET_TARGETING_DATUM = new /datum/targetting_datum/basic/not_friends(),
		AIBLK_HUMAN_NPC_SWINGS_TAKEN = 0,
		AIBLK_HUMAN_NPC_SWINGS_TARGET = null,
		AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER = 0,
		AIBLK_HUMAN_NPC_LAST_ATTACK_ZONE = null,
		AIBLK_HUMAN_NPC_WEAKPOINT = null,
		AIBLK_HUMAN_NPC_JUMP_COOLDOWN = 0,
		AIBLK_HUMAN_NPC_HARASS_MODE = FALSE,
		AIBLK_HUMAN_NPC_HARASS_RETREATING = FALSE,
		AIBLK_HUMAN_NPC_HARASS_COOLDOWN = 0,
	)

/datum/behavior_tree/node/selector/human_npc_tree/melee

/datum/behavior_tree/node/selector/human_npc_tree/archer
	archer = TRUE
	initial_blackboard = alist(
		AIBLK_WEAPON_TYPE = /obj/item/rogueweapon,
		AIBLK_ARMOR_CLASS = 2,
		AIBLK_TARGETTING_DATUM = new /datum/targetting_datum/basic(),
		AIBLK_PET_TARGETING_DATUM = new /datum/targetting_datum/basic/not_friends(),
		AIBLK_HUMAN_NPC_SWINGS_TAKEN = 0,
		AIBLK_HUMAN_NPC_SWINGS_TARGET = null,
		AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER = 0,
		AIBLK_HUMAN_NPC_LAST_ATTACK_ZONE = null,
		AIBLK_HUMAN_NPC_WEAKPOINT = null,
		AIBLK_HUMAN_NPC_JUMP_COOLDOWN = 0,
		AIBLK_HUMAN_NPC_HARASS_MODE = FALSE,
		AIBLK_HUMAN_NPC_HARASS_RETREATING = FALSE,
		AIBLK_HUMAN_NPC_HARASS_COOLDOWN = 0,
		AIBLK_ARCHER_NPC_BOW = null,
		AIBLK_ARCHER_NPC_QUIVER = null,
		AIBLK_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY = 0,
		AIBLK_ARCHER_NPC_TARGET_ARROW = null,
		AIBLK_ARCHER_NPC_STASHED_WEAPON = null,
		AIBLK_ARCHER_NPC_NEXT_SHOT = 0,
		AIBLK_ARCHER_NPC_REPOSITION_TURF = null,
		AIBLK_ARCHER_NPC_REPOSITION_UNTIL = 0,
	)

/datum/behavior_tree/node/selector/human_npc_tree/possess_pawn(mob/living/owner)
	owner.AddComponent(/datum/component/ai_inventory_manager)
	owner.AddElement(/datum/element/interrupt_on_damage)
	owner.AddComponent(/datum/component/combat_vocalizer)
	var/datum/behavior_tree/node/parallel/root/root = owner.ai_root
	root.blackboard[AIBLK_SCAN_READY_AT] = next_think_pass(world.time)
	humanoid_wait_first_pass(root.blackboard)
	root.update_move_delay()
	root.RegisterSignal(owner, COMSIG_MOB_MOVESPEED_UPDATED, TYPE_PROC_REF(/datum/behavior_tree/node/parallel/root, update_move_delay), override = TRUE)

/datum/behavior_tree/node/selector/human_npc_tree/before_scan(mob/living/carbon/human/owner, list/blackboard)
	humanoid_run_queued_find(owner, blackboard)
	humanoid_think_if_due(owner, owner.ai_root, blackboard)

/datum/behavior_tree/node/selector/human_npc_tree/scan_blocked(mob/living/carbon/human/owner, list/blackboard)
	if(humanoid_obeying(owner, blackboard))
		return TRUE
	if(humanoid_equipping(blackboard))
		return TRUE
	if(humanoid_ranged(blackboard))
		return TRUE
	var/mob/living/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	return !QDELETED(current_target) && owner.npc_climb_trunk_for(current_target)

/datum/behavior_tree/node/selector/human_npc_tree/unpossess_pawn(mob/living/owner)
	humanoid_abort_bow(owner, owner.ai_root?.blackboard)
	owner.ai_root?.UnregisterSignal(owner, COMSIG_MOB_MOVESPEED_UPDATED)
	owner.RemoveElement(/datum/element/interrupt_on_damage)
	qdel(owner.GetComponent(/datum/component/ai_inventory_manager))
	qdel(owner.GetComponent(/datum/component/combat_vocalizer))

/datum/behavior_tree/node/parallel/root/proc/update_move_delay()
	SIGNAL_HANDLER
	if(pawn)
		next_move_delay = CEILING(max(pawn.cached_multiplicative_slowdown, SIMPLEMOB_MINIMUM_MOVE_DELAY), world.tick_lag)

/datum/behavior_tree/node/selector/human_npc_logic
	my_nodes = list(
		/datum/behavior_tree/node/action/carbon_target_memory,
		/datum/behavior_tree/node/action/carbon_utilities,
		/datum/behavior_tree/node/sequence/flee,
		/datum/behavior_tree/node/sequence/combat_human,
		/datum/behavior_tree/node/action/carbon_pursue_search,
	)

/datum/behavior_tree/node/action/carbon_target_memory
	my_action = /bt_action/carbon_target_memory

/bt_action/carbon_target_memory/evaluate(mob/living/user, atom/target, list/blackboard)
	var/mob/living/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(current_target) || QDELETED(current_target))
		return NODE_FAILURE
	if(blackboard[AIBLK_PURSUIT_SEEN_TARGET] != current_target)
		blackboard[AIBLK_PURSUIT_SEEN_TARGET] = current_target
		blackboard[AIBLK_PURSUIT_LAST_SEEN_AT] = world.time
		blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] = get_turf(current_target)
	if(world.time < (blackboard[AIBLK_PURSUIT_MEMORY_AT] || 0))
		return NODE_FAILURE
	blackboard[AIBLK_PURSUIT_MEMORY_AT] = world.time + 0.5 SECONDS
	if(get_dist(user, current_target) > 7 || los_blocked(user, current_target, TRUE))
		return NODE_FAILURE
	blackboard[AIBLK_PURSUIT_LAST_SEEN_AT] = world.time
	blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] = get_turf(current_target)
	return NODE_FAILURE

/datum/behavior_tree/node/action/carbon_pursue_search
	my_action = /bt_action/carbon_pursue_search

/// Goes to the last known location, then searches
/bt_action/carbon_pursue_search/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
		blackboard -= AIBLK_PURSUIT_LOST_AT
		blackboard -= AIBLK_PURSUIT_SEARCH_FROM
		return NODE_FAILURE
	var/turf/last_known = blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC]
	if(!last_known)
		return NODE_FAILURE
	var/mob/living/lost = blackboard[AIBLK_PURSUIT_SEEN_TARGET]
	var/datum/targetting_datum/targetting = blackboard[AIBLK_TARGETTING_DATUM]
	if(blackboard[AIBLK_BASIC_MOB_FLEEING] || QDELETED(lost) || (targetting && !targetting.can_attack(user, lost)))
		forget(user, blackboard)
		return NODE_FAILURE
	if(!blackboard[AIBLK_PURSUIT_LOST_AT])
		blackboard[AIBLK_PURSUIT_LOST_AT] = world.time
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

/bt_action/carbon_pursue_search/proc/search_step(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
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

/bt_action/carbon_pursue_search/proc/forget(mob/living/user, list/blackboard)
	SSai.release_claim(user)
	blackboard -= AIBLK_PURSUIT_SEEN_TARGET
	blackboard -= AIBLK_PURSUIT_LAST_SEEN_AT
	blackboard -= AIBLK_PURSUIT_LAST_KNOWN_LOC
	blackboard -= AIBLK_PURSUIT_LOST_AT
	blackboard -= AIBLK_PURSUIT_SEARCH_FROM
	blackboard -= AIBLK_PURSUIT_SEARCH_AT
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()

/bt_action/carbon_pursue_search/abort(mob/living/user, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()

/datum/behavior_tree/node/sequence/combat_human
	my_nodes = list(
		/datum/behavior_tree/node/action/has_current_target,
		/datum/behavior_tree/node/action/carbon_techniques,
		/datum/behavior_tree/node/action/attack_obstructions,
		/datum/behavior_tree/node/action/melee/human,
	)

#define HUMANOID_UTIL_TRAVEL "travel"
#define HUMANOID_UTIL_FOLLOW "follow"
#define HUMANOID_UTIL_CLIMB "climb"
#define HUMANOID_UTIL_HALT "halt"
#define HUMANOID_UTIL_EQUIP "equip"
#define HUMANOID_UTIL_LOOT "loot"
#define HUMANOID_UTIL_BOW "bow"
#define HUMANOID_UTIL_RETRIEVE "retrieve"

/datum/behavior_tree/node/action/carbon_techniques
	my_action = /bt_action/carbon_techniques

/bt_action/carbon_techniques/evaluate(mob/living/carbon/human/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/mob/living/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		return NODE_FAILURE
	if(user.doing)
		return NODE_SUCCESS
	if(blackboard[AIBLK_TECH_HELP_QUEUED] && world.time >= (blackboard[AIBLK_TECH_HELP_READY_AT] || 0))
		user.npc_call_for_help(current_target)
		blackboard[AIBLK_TECH_HELP_READY_AT] = world.time + 45 SECONDS
		blackboard -= AIBLK_TECH_HELP_QUEUED
	var/obj/item/knife = blackboard[AIBLK_TECH_THROW_KNIFE]
	if(knife && world.time >= (blackboard[AIBLK_TECH_THROW_READY_AT] || 0))
		var/result = user.npc_throwable_step(knife, current_target)
		if(!isnull(result) && result != TRUE)
			blackboard[AIBLK_TECH_THROW_READY_AT] = result
		else
			blackboard[AIBLK_TECH_THROW_READY_AT] = world.time + 4 SECONDS
			humanoid_end_throw(user, blackboard)
	if(blackboard[AIBLK_TECH_KICK_QUEUED] && world.time >= (blackboard[AIBLK_TECH_KICK_READY_AT] || 0))
		blackboard -= AIBLK_TECH_KICK_QUEUED
		blackboard[AIBLK_TECH_KICK_READY_AT] = world.time + 0.5 SECONDS
		if(!user.npc_kick_perform(current_target))
			root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
		return NODE_RUNNING
	if(blackboard[AIBLK_TECH_LEAP_QUEUED] && world.time >= (blackboard[AIBLK_TECH_LEAP_READY_AT] || 0))
		blackboard -= AIBLK_TECH_LEAP_QUEUED
		blackboard[AIBLK_TECH_LEAP_READY_AT] = world.time + 0.5 SECONDS
		blackboard[AIBLK_LEAP_TICK] = world.time
		if(!user.pulledby && !user.incapacitated() && isturf(user.loc) && (user.mobility_flags & MOBILITY_MOVE))
			user.npc_leap_perform(current_target)
		return NODE_RUNNING
	return NODE_SUCCESS

/proc/humanoid_end_throw(mob/living/user, list/blackboard)
	if(!blackboard[AIBLK_TECH_THROW_KNIFE])
		return
	blackboard -= AIBLK_TECH_THROW_KNIFE
	user.npc_throwable_finish()

/bt_action/carbon_techniques/abort(mob/living/user, list/blackboard)
	blackboard -= AIBLK_TECH_HELP_QUEUED
	blackboard -= AIBLK_TECH_KICK_QUEUED
	blackboard -= AIBLK_TECH_LEAP_QUEUED
	humanoid_end_throw(user, blackboard)

/datum/behavior_tree/node/action/carbon_utilities
	my_action = /bt_action/carbon_utilities

/bt_action/carbon_utilities/evaluate(mob/living/carbon/human/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	humanoid_run_queued_find(user, blackboard)
	humanoid_think_if_due(user, root, blackboard)
	switch(blackboard[AIBLK_UTIL_CHOICE])
		if(HUMANOID_UTIL_TRAVEL)
			return travel(user, root, blackboard)
		if(HUMANOID_UTIL_FOLLOW)
			return follow(user, root, blackboard)
		if(HUMANOID_UTIL_CLIMB)
			return climb(user, root, blackboard)
		if(HUMANOID_UTIL_EQUIP)
			return equip(user, root, blackboard)
		if(HUMANOID_UTIL_BOW)
			return bow(user, root, blackboard)
		if(HUMANOID_UTIL_RETRIEVE)
			return retrieve(user, root, blackboard)
		if(HUMANOID_UTIL_LOOT)
			return loot(user, root, blackboard)
		if(HUMANOID_UTIL_HALT)
			return NODE_RUNNING
	return NODE_FAILURE

/bt_action/carbon_utilities/proc/travel(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/destination = blackboard[AIBLK_TRAVEL_DESTINATION]
	if(QDELETED(destination))
		blackboard -= AIBLK_UTIL_CHOICE
		return NODE_FAILURE
	root.movement_upkeep(destination)
	if(get_turf(user) != get_turf(destination))
		root.hybrid_move(destination)
		return NODE_RUNNING
	root.clear_blackboard_key(AIBLK_TRAVEL_DESTINATION)
	blackboard -= AIBLK_UTIL_CHOICE
	if(root.path || root.move_destination)
		user.clear_ai_path()
	return NODE_RUNNING

/bt_action/carbon_utilities/proc/follow(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/following = blackboard[AIBLK_FOLLOW_TARGET]
	if(QDELETED(following))
		blackboard -= AIBLK_UTIL_CHOICE
		return NODE_FAILURE
	root.movement_upkeep(following)
	if(get_dist(user, following) > 1)
		root.hybrid_move(following)
	else if(root.path || root.move_destination)
		user.clear_ai_path()
	return NODE_RUNNING

/bt_action/carbon_utilities/proc/climb(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/obj/structure/flora/newtree/trunk = blackboard[AIBLK_UTIL_TRUNK]
	if(QDELETED(trunk))
		blackboard -= AIBLK_UTIL_CHOICE
		return NODE_FAILURE
	root.movement_upkeep(trunk)
	if(get_dist(user, trunk) > 1)
		root.hybrid_move(trunk)
		return NODE_RUNNING
	if(user.doing || world.time < (blackboard[AIBLK_UTIL_CLIMB_READY_AT] || 0))
		return NODE_RUNNING
	blackboard[AIBLK_UTIL_CLIMB_READY_AT] = world.time + 1 SECONDS
	if(root.path || root.move_destination)
		user.clear_ai_path()
	blackboard -= AIBLK_UTIL_TRUNK
	blackboard -= AIBLK_UTIL_CHOICE
	INVOKE_ASYNC(user, TYPE_PROC_REF(/mob/living/carbon/human, npc_climb_tree), trunk)
	return NODE_RUNNING

/bt_action/carbon_utilities/proc/equip(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(user.doing)
		return NODE_RUNNING
	var/obj/item/weapon = blackboard[AIBLK_MOB_EQUIP_TARGET]
	if(!QDELETED(weapon))
		root.movement_upkeep(weapon)
	if(!QDELETED(weapon) && !user.CanReach(weapon))
		if(isturf(weapon.loc))
			if(root.hybrid_move(weapon))
				return NODE_RUNNING
			root.set_blackboard_key(AIBLK_UNREACHABLE_WEAPON, weapon)
	if(!QDELETED(weapon) && user.CanReach(weapon))
		user.npc_equip_weapon(weapon)
	root.clear_blackboard_key(AIBLK_MOB_EQUIP_TARGET)
	blackboard -= AIBLK_UTIL_CHOICE
	blackboard[AIBLK_TECH_THINK_AT] = next_think_pass(world.time + world.tick_lag)
	if(root.path || root.move_destination)
		user.clear_ai_path()
	return NODE_RUNNING

/bt_action/carbon_utilities/proc/loot(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(user.doing)
		return NODE_RUNNING
	var/obj/item/item = blackboard[AIBLK_LOOT_TARGET]
	if(!QDELETED(item))
		root.movement_upkeep(item)
	if(QDELETED(item) || !isturf(item.loc))
		blackboard -= AIBLK_UTIL_CHOICE
		root.clear_blackboard_key(AIBLK_LOOT_TARGET)
		return NODE_FAILURE
	if(!user.CanReach(item))
		root.hybrid_move(item)
		return NODE_RUNNING
	if(world.time < (blackboard[AIBLK_UTIL_LOOT_READY_AT] || 0))
		return NODE_RUNNING
	blackboard[AIBLK_UTIL_LOOT_READY_AT] = world.time + 0.5 SECONDS
	if(root.path || root.move_destination)
		user.clear_ai_path()
	var/result = user.npc_loot_pick_up(item, user.GetComponent(/datum/component/ai_inventory_manager))
	if(result == NPC_LOOT_NO_ROOM)
		var/list/blacklist = blackboard[AIBLK_LOOT_BLACKLIST]
		LAZYADD(blacklist, item)
		blackboard[AIBLK_LOOT_BLACKLIST] = blacklist
		// Unblacklist after 5 minutes
		addtimer(CALLBACK(root, TYPE_PROC_REF(/datum/behavior_tree/node/parallel/root, remove_thing_from_blackboard_key), AIBLK_LOOT_BLACKLIST, item), 5 MINUTES)
	root.clear_blackboard_key(AIBLK_LOOT_TARGET)
	blackboard -= AIBLK_UTIL_CHOICE
	return NODE_RUNNING

/bt_action/carbon_utilities/proc/bow(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	root.movement_upkeep(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
	if(!user.doing && world.time >= (blackboard[AIBLK_UTIL_BOW_READY_AT] || 0))
		blackboard[AIBLK_UTIL_BOW_READY_AT] = world.time + 0.2 SECONDS
		var/mob/living/target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
		if(user.npc_bow_step_sleeps())
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(humanoid_bow_step), user, target)
		else
			humanoid_bow_step(user, target)
	if(blackboard[AIBLK_UTIL_CHOICE] == HUMANOID_UTIL_BOW)
		humanoid_follow_move_goal(user, root, blackboard)
	return NODE_RUNNING

/bt_action/carbon_utilities/proc/retrieve(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(user.doing)
		return NODE_RUNNING
	var/obj/item/arrow = blackboard[AIBLK_ARCHER_NPC_TARGET_ARROW]
	if(!QDELETED(arrow))
		root.movement_upkeep(arrow)
	if(!QDELETED(arrow) && isturf(arrow.loc) && !user.CanReach(arrow))
		root.hybrid_move(arrow)
		return NODE_RUNNING
	if(world.time < (blackboard[AIBLK_UTIL_RETRIEVE_READY_AT] || 0))
		return NODE_RUNNING
	blackboard[AIBLK_UTIL_RETRIEVE_READY_AT] = world.time + 0.5 SECONDS
	if(root.path || root.move_destination)
		user.clear_ai_path()
	user.npc_retrieve_arrow(arrow)
	root.clear_blackboard_key(AIBLK_ARCHER_NPC_TARGET_ARROW)
	blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_HALT
	return NODE_RUNNING

/bt_action/carbon_utilities/abort(mob/living/user, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination) && (blackboard[AIBLK_UTIL_CHOICE] in list(HUMANOID_UTIL_TRAVEL, HUMANOID_UTIL_FOLLOW, HUMANOID_UTIL_CLIMB, HUMANOID_UTIL_EQUIP, HUMANOID_UTIL_LOOT, HUMANOID_UTIL_BOW, HUMANOID_UTIL_RETRIEVE)))
		user.clear_ai_path()
	humanoid_abort_bow(user, blackboard)

/proc/humanoid_think_if_due(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(world.time < (blackboard[AIBLK_TECH_THINK_AT] || 0) || blackboard[AIBLK_UTIL_CHOICE] == HUMANOID_UTIL_EQUIP)
		return
	blackboard[AIBLK_TECH_THINK_AT] = next_think_pass(world.time + world.tick_lag)
	humanoid_think(user, root, blackboard)

/proc/humanoid_obeying(mob/living/user, list/blackboard)
	if(SHOULD_RESIST(user))
		return FALSE
	var/mob/living/threat = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!isliving(threat) || QDELETED(threat) || threat.stat == DEAD)
		threat = blackboard[AIBLK_HIGHEST_THREAT_MOB]
	if(isliving(threat) && !QDELETED(threat) && threat.stat != DEAD)
		return FALSE
	return blackboard[AIBLK_TRAVEL_DESTINATION] || blackboard[AIBLK_FOLLOW_TARGET]

/proc/humanoid_think(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/previous = blackboard[AIBLK_UTIL_CHOICE]
	blackboard -= AIBLK_UTIL_CHOICE
	humanoid_think_pass(user, root, blackboard)
	var/now = blackboard[AIBLK_UTIL_CHOICE]
	if(previous == HUMANOID_UTIL_LOOT && now != HUMANOID_UTIL_LOOT)
		root.clear_blackboard_key(AIBLK_LOOT_TARGET)
		if(root.path || root.move_destination)
			user.clear_ai_path()
	if(previous == HUMANOID_UTIL_RETRIEVE && now != HUMANOID_UTIL_RETRIEVE)
		root.clear_blackboard_key(AIBLK_ARCHER_NPC_TARGET_ARROW)
		if(root.path || root.move_destination)
			user.clear_ai_path()
	if(blackboard[AIBLK_UTIL_BOWING] && now != HUMANOID_UTIL_BOW)
		humanoid_leave_bow(user, blackboard)

/proc/humanoid_think_pass(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/seconds_per_tick = BT_THINK_INTERVAL * 0.1
	var/mob/living/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		current_target = null
	// Only plan techniques when the combat branch would run
	var/fighting = current_target && !blackboard[AIBLK_BASIC_MOB_FLEEING]

	if(humanoid_obeying(user, blackboard))
		if(blackboard[AIBLK_TRAVEL_DESTINATION])
			blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_TRAVEL
		else if(get_dist(user, blackboard[AIBLK_FOLLOW_TARGET]) > 12)
			root.clear_blackboard_key(AIBLK_FOLLOW_TARGET)
			blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_HALT
		else
			blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_FOLLOW
		if(fighting)
			blackboard -= AIBLK_TECH_HELP_QUEUED
		humanoid_drop_after_restraints(user, root, blackboard)
		return

	if(fighting)
		if(user.npc_help_wanted())
			blackboard[AIBLK_TECH_HELP_QUEUED] = TRUE
		else
			blackboard -= AIBLK_TECH_HELP_QUEUED

	if(user.npc_break_restraints_wanted(seconds_per_tick))
		blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_HALT
		humanoid_drop_after_restraints(user, root, blackboard)
		humanoid_struggle_if_ready(user, blackboard)
		return

	if(fighting)
		var/obj/item/knife = user.npc_throwable_wanted(current_target)
		if(knife)
			if(!blackboard[AIBLK_TECH_THROW_KNIFE])
				blackboard[AIBLK_TECH_THROW_KNIFE] = knife
		else
			humanoid_end_throw(user, blackboard)

	if(user.npc_wield_wanted() && !user.doing)
		user.npc_wield()

	if(fighting)
		if(user.npc_kick_wanted(current_target))
			blackboard[AIBLK_TECH_KICK_QUEUED] = TRUE
			humanoid_drop_melee(user, blackboard)
			blackboard -= AIBLK_TECH_LEAP_QUEUED
			return
		humanoid_drop_kick(root, blackboard)

	if(user.npc_resist_wanted(blackboard[AIBLK_RESISTING]))
		if(isliving(user.pulledby))
			root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, user.pulledby)
			root.set_blackboard_key(AIBLK_HIGHEST_THREAT_MOB, user.pulledby)
		if(!user.doing && !blackboard[AIBLK_SWING_AT])
			INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(humanoid_resist), user)

	if(user.npc_stand_wanted(seconds_per_tick))
		blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_HALT
		humanoid_drop_after_stand(user, blackboard)
		if(!user.doing)
			INVOKE_ASYNC(user, TYPE_PROC_REF(/mob/living, stand_up))
		return

	if(current_target && blackboard[AIBLK_BASIC_MOB_FLEEING])
		return

	if(current_target)
		var/obj/structure/flora/newtree/trunk = user.npc_climb_trunk_for(current_target)
		if(trunk)
			blackboard[AIBLK_UTIL_TRUNK] = trunk
			blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_CLIMB
			humanoid_drop_after_stand(user, blackboard)
			return
	blackboard -= AIBLK_UTIL_TRUNK

	var/datum/behavior_tree/node/selector/human_npc_tree/tree = root.possessed_tree
	if(tree.archer)
		if(user.npc_arrow_wanted())
			blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_RETRIEVE
			humanoid_drop_after_stand(user, blackboard)
			return
		if(user.npc_bow_wanted())
			if(blackboard[AIBLK_UTIL_BOWING] || user.npc_bow_setup(current_target))
				blackboard[AIBLK_UTIL_BOWING] = TRUE
				blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_BOW
				humanoid_drop_after_stand(user, blackboard)
				return
			_restore_stashed_weapon(user)

	if(fighting)
		if(user.npc_leap_wanted(current_target, root.path))
			blackboard[AIBLK_TECH_LEAP_QUEUED] = TRUE
		else
			blackboard -= AIBLK_TECH_LEAP_QUEUED

	if(current_target)
		if(!user.npc_melee_waits_for_weapon())
			return
		humanoid_drop_melee(user, blackboard)
		blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_HALT

	var/obj/item/equip_target = blackboard[AIBLK_MOB_EQUIP_TARGET]
	if(QDELETED(equip_target) && !ai_npc_has_weapon(user))
		if(isnull(blackboard[AIBLK_UTIL_FIND_QUEUED]))
			blackboard[AIBLK_UTIL_FIND_QUEUED] = world.time
			blackboard[AIBLK_UTIL_FIND_TARGET] = current_target
	else
		blackboard -= AIBLK_UTIL_FIND_QUEUED

	if(equip_target)
		if(ai_npc_has_weapon(user))
			root.clear_blackboard_key(AIBLK_MOB_EQUIP_TARGET)
		else
			blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_EQUIP
			return

	humanoid_think_loot(user, root, blackboard)

/// Runs a queued weapon search
/proc/humanoid_run_queued_find(mob/living/carbon/human/user, list/blackboard)
	var/queued_at = blackboard[AIBLK_UTIL_FIND_QUEUED]
	if(isnull(queued_at) || world.time <= queued_at || user.doing)
		return
	blackboard -= AIBLK_UTIL_FIND_QUEUED
	var/atom/planned_target = blackboard[AIBLK_UTIL_FIND_TARGET]
	blackboard -= AIBLK_UTIL_FIND_TARGET
	if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] != planned_target)
		return
	GLOB.humanoid_weapon_finder.evaluate(user, null, blackboard)

/proc/humanoid_wait_first_pass(list/blackboard)
	blackboard[AIBLK_TECH_THINK_AT] = next_think_pass(world.time)

/proc/humanoid_ranged(list/blackboard)
	return blackboard[AIBLK_UTIL_CHOICE] == HUMANOID_UTIL_BOW || blackboard[AIBLK_UTIL_CHOICE] == HUMANOID_UTIL_RETRIEVE

/proc/humanoid_bow_step(mob/living/carbon/human/user, mob/living/target)
	if(user.npc_bow_step(target))
		return
	var/list/blackboard = user.ai_root?.blackboard
	if(QDELETED(user) || !blackboard || blackboard[AIBLK_UTIL_CHOICE] != HUMANOID_UTIL_BOW)
		return
	humanoid_leave_bow(user, blackboard)
	blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_HALT

/proc/humanoid_abort_bow(mob/living/carbon/human/user, list/blackboard)
	if(blackboard?[AIBLK_UTIL_CHOICE] != HUMANOID_UTIL_BOW)
		return
	humanoid_leave_bow(user, blackboard)
	blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_HALT

/proc/humanoid_leave_bow(mob/living/carbon/human/user, list/blackboard)
	blackboard -= AIBLK_UTIL_BOWING
	blackboard -= AIBLK_MOVE_GOAL
	user.npc_bow_end()
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(root && (root.path || root.move_destination))
		user.clear_ai_path()

/proc/humanoid_follow_move_goal(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/atom/goal = blackboard[AIBLK_MOVE_GOAL]
	if(QDELETED(goal))
		blackboard -= AIBLK_MOVE_GOAL
		return
	if(get_turf(user) == get_turf(goal))
		if(root.path || root.move_destination)
			user.clear_ai_path()
		return
	root.hybrid_move(goal)

/proc/humanoid_equipping(list/blackboard)
	return blackboard[AIBLK_UTIL_CHOICE] == HUMANOID_UTIL_EQUIP

/proc/humanoid_think_loot(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] || blackboard[AIBLK_BASIC_MOB_FLEEING])
		return
	if(world.time < (blackboard[AIBLK_LOOT_NEXT_SCAN] || 0))
		return
	if(user.incapacitated())
		return
	var/datum/component/ai_inventory_manager/inv = user.GetComponent(/datum/component/ai_inventory_manager)
	if(!inv)
		return
	if(!inv.has_any_space())
		root.set_blackboard_key(AIBLK_LOOT_NEXT_SCAN, world.time + 12 SECONDS)
		return
	root.set_blackboard_key(AIBLK_LOOT_NEXT_SCAN, world.time + 4 SECONDS)
	var/obj/item/candidate = user.npc_loot_candidate(7, blackboard[AIBLK_LOOT_BLACKLIST])
	if(!candidate)
		return
	root.set_blackboard_key(AIBLK_LOOT_TARGET, candidate)
	blackboard[AIBLK_UTIL_CHOICE] = HUMANOID_UTIL_LOOT

GLOBAL_DATUM_INIT(humanoid_weapon_finder, /bt_action/find/weapon, new)

/bt_action/find/weapon
	search_ready_key = AIBLK_WEAPON_SEARCH_READY_AT
	search_field_key = AIBLK_WEAPON_SEARCH_FIELD
	set_key = AIBLK_MOB_EQUIP_TARGET
	watches_weapons = TRUE

/bt_action/find/weapon/wants_search(mob/living/carbon/human/user, list/blackboard)
	return ..() && !ai_npc_has_weapon(user)

/bt_action/find/weapon/search(mob/living/carbon/human/user, list/blackboard)
	return user.npc_find_better_weapon(blackboard[AIBLK_WEAPON_TYPE], search_range)

/bt_action/find/weapon/atom_allowed(atom/movable/checking, mob/living/carbon/human/user, list/blackboard)
	return user.npc_weapon_wanted(checking, blackboard[AIBLK_WEAPON_TYPE])

/bt_action/find/weapon/found_atom(mob/living/user, atom/found, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	root.set_blackboard_key(set_key, found)
	var/datum/field = blackboard[search_field_key]
	if(field)
		qdel(field)
	blackboard[search_ready_key] = world.time + 2 SECONDS

/proc/humanoid_drop_kick(datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(!blackboard[AIBLK_TECH_KICK_QUEUED])
		return
	blackboard -= AIBLK_TECH_KICK_QUEUED
	root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)

/proc/humanoid_drop_after_restraints(mob/living/user, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	humanoid_end_throw(user, blackboard)
	humanoid_drop_kick(root, blackboard)
	humanoid_drop_after_stand(user, blackboard)

/proc/humanoid_drop_after_stand(mob/living/user, list/blackboard)
	blackboard -= AIBLK_TECH_LEAP_QUEUED
	humanoid_drop_melee(user, blackboard)

/proc/humanoid_struggle_if_ready(mob/living/carbon/user, list/blackboard)
	if(user.doing || blackboard[AIBLK_UTIL_STRUGGLING] || world.time < (blackboard[AIBLK_UTIL_STRUGGLE_READY_AT] || 0))
		return
	blackboard[AIBLK_UTIL_STRUGGLING] = TRUE
	INVOKE_ASYNC(GLOBAL_PROC, GLOBAL_PROC_REF(humanoid_struggle), user)

/proc/humanoid_struggle(mob/living/carbon/user)
	user.npc_break_restraints()
	var/list/blackboard = user.ai_root?.blackboard
	if(QDELETED(user) || !blackboard)
		return
	blackboard -= AIBLK_UTIL_STRUGGLING
	blackboard[AIBLK_UTIL_STRUGGLE_READY_AT] = world.time + 45 SECONDS

/proc/humanoid_resist(mob/living/user)
	user.ai_root?.blackboard[AIBLK_RESISTING] = TRUE
	var/still_resisting = user.npc_resist()
	if(!QDELETED(user) && user.ai_root)
		user.ai_root.blackboard[AIBLK_RESISTING] = still_resisting

/proc/humanoid_drop_melee(mob/living/user, list/blackboard)
	if(!blackboard[AIBLK_MELEE_PREPARED])
		return
	blackboard -= AIBLK_MELEE_PREPARED
	blackboard -= AIBLK_MELEE_APPROACH
	blackboard -= AIBLK_SWING_MODIFIERS
	SSai.release_claim(user)
	if(!blackboard[AIBLK_HIGHEST_THREAT_MOB])
		user.ai_root?.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
	SEND_SIGNAL(user, COMSIG_COMBAT_TARGET_SET, FALSE)

#undef HUMANOID_UTIL_TRAVEL
#undef HUMANOID_UTIL_FOLLOW
#undef HUMANOID_UTIL_CLIMB
#undef HUMANOID_UTIL_HALT
#undef HUMANOID_UTIL_EQUIP
#undef HUMANOID_UTIL_LOOT
#undef HUMANOID_UTIL_BOW
#undef HUMANOID_UTIL_RETRIEVE

/datum/behavior_tree/node/sequence/movement_tree/human
	my_nodes = list(
		/datum/behavior_tree/node/action/check_move_valid/human,
		/datum/behavior_tree/node/action/check_has_path,
		/datum/behavior_tree/node/action/process_movement/human,
	)

/datum/behavior_tree/node/action/process_movement/human
	my_action = /bt_action/process_movement/human

/bt_action/process_movement/human/step_failed(mob/living/user, datum/behavior_tree/node/parallel/root/root)
	. = ..()
	// Repath around whatever's blocking
	if(root.path || root.move_destination)
		user.clear_ai_path()

/datum/behavior_tree/node/action/check_move_valid/human
	my_action = /bt_action/check_move_valid/human

/bt_action/check_move_valid/human/evaluate(mob/living/user, atom/target, list/blackboard)
	if(user.pulledby)
		return NODE_FAILURE
	if(blackboard[AIBLK_RELOADING] && !blackboard[AIBLK_BASIC_MOB_FLEEING])
		return NODE_FAILURE
	return ..()

/datum/behavior_tree/node/action/melee/human
	my_action = /bt_action/melee/human

/bt_action/melee/human
	sidestep_chance = 15
	sidestep_seeks_flank = FALSE

/bt_action/melee/human/evaluate(mob/living/carbon/human/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		abort(user, blackboard)
		return NODE_SUCCESS
	if(blackboard[AIBLK_SWING_AT])
		return NODE_RUNNING
	if(blackboard[AIBLK_MELEE_PREPARED] != current_target)
		if(!blackboard[AIBLK_ENGAGE_AT])
			blackboard[AIBLK_ENGAGE_AT] = next_think_pass(world.time + world.tick_lag)
		if(world.time < blackboard[AIBLK_ENGAGE_AT])
			return NODE_RUNNING
		blackboard -= AIBLK_ENGAGE_AT
		if(!user.npc_melee_prepare(current_target))
			return NODE_FAILURE
		blackboard[AIBLK_MELEE_PREPARED] = current_target
		blackboard[AIBLK_MELEE_APPROACH] = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION] || current_target
		leash_check_due(user, blackboard[AIBLK_MELEE_APPROACH], blackboard)
	var/atom/approach = blackboard[AIBLK_MELEE_APPROACH]
	if(QDELETED(approach) || (leash_check_due(user, approach, blackboard) && !root.target_in_leash(approach)))
		abort(user, blackboard)
		return NODE_SUCCESS
	track_sneaking(user, approach, blackboard)
	if(prob(8))
		user.emote("cidle")
	var/reach = 1
	if(isliving(approach))
		reach = max(reach, user.used_intent?.reach || 1)
	var/in_range = user.CanReach(approach, user.get_active_held_item()) && get_dist(user, approach) <= reach
	if(in_range || blackboard[AIBLK_SNEAK_FAILS] > 4)
		blackboard -= AIBLK_SNEAK_FAILS
		blackboard -= AIBLK_PATH_ATTEMPTS
		if(root.path || root.move_destination)
			user.clear_ai_path()
		if(user.doing || (blackboard[AIBLK_MELEE_READY_AT] || 0) > world.time)
			return NODE_RUNNING
		return begin_swing(user, root, current_target, blackboard)
	root.hybrid_move(approach)
	return NODE_RUNNING

/// Moves along a Rust nav path, gives up after 12 repaths
/datum/behavior_tree/node/parallel/root/proc/hybrid_move(atom/goal)
	var/mob/living/user = pawn
	if((move_destination != goal || !length(path)) && world.time >= (blackboard[AIBLK_REPATH_READY_AT] || 0))
		blackboard[AIBLK_REPATH_READY_AT] = world.time + 0.5 SECONDS
		var/attempts = (blackboard[AIBLK_PATH_ATTEMPTS] || 0) + 1
		blackboard[AIBLK_PATH_ATTEMPTS] = attempts
		if(attempts >= 12)
			blackboard -= AIBLK_PATH_ATTEMPTS
			cancel_actions()
			return FALSE
		user.set_ai_path_to(goal)
	return TRUE

/bt_action/melee/human/proc/leash_check_due(mob/living/user, atom/approach, list/blackboard)
	var/turf/target_turf = get_turf(approach)
	var/cell = GET_SPATIAL_INDEX(user.x) + GET_SPATIAL_INDEX(user.y) * 1000 + user.z * 1000000
	. = blackboard[AIBLK_LEASH_TURF] != target_turf || blackboard[AIBLK_LEASH_CELL] != cell
	blackboard[AIBLK_LEASH_TURF] = target_turf
	blackboard[AIBLK_LEASH_CELL] = cell

/bt_action/melee/human/proc/track_sneaking(mob/living/user, atom/approach, list/blackboard)
	if(!isliving(approach))
		return
	var/mob/living/living_target = approach
	if(!living_target.rogue_sneaking)
		blackboard -= AIBLK_SNEAK_FAILS
		return
	if(!user.npc_detect_sneak(living_target, 0))
		blackboard[AIBLK_SNEAK_FAILS] = (blackboard[AIBLK_SNEAK_FAILS] || 0) + 1

/bt_action/melee/human/begin_swing(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/list/modifiers = user.npc_melee_pre_swing(current_target, blackboard[AIBLK_TARGETTING_DATUM], AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION)
	if(isnull(modifiers))
		abort(user, blackboard)
		return NODE_SUCCESS
	if(!islist(modifiers))
		end_swing(blackboard)
		return NODE_RUNNING
	var/reaction_time = user.npc_reaction_time()
	blackboard[AIBLK_SWING_TURF] = get_turf(current_target)
	blackboard[AIBLK_SWING_MODIFIERS] = modifiers
	blackboard[AIBLK_SWING_AT] = world.time + reaction_time
	INVOKE_ASYNC(src, PROC_REF(timed_resolve), user, current_target, reaction_time)
	return NODE_RUNNING

/bt_action/melee/human/resolve_swing(mob/living/carbon/human/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/list/modifiers = blackboard[AIBLK_SWING_MODIFIERS] || list()
	var/atom/swing_at = user.pick_swing_target(current_target, blackboard[AIBLK_SWING_TURF], blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION])
	if(!swing_at)
		end_swing(blackboard)
		abort(user, blackboard)
		return FALSE
	root.ai_interact(swing_at, TRUE, TRUE, modifiers)
	if(QDELETED(user) || !user.ai_root)
		return FALSE
	user.npc_melee_post_swing(current_target, modifiers, TRUE, sidestep_chance, null, sidestep_seeks_flank)
	end_swing(blackboard)
	return TRUE

/bt_action/melee/human/end_swing(list/blackboard)
	blackboard -= AIBLK_SWING_MODIFIERS
	return ..()

/bt_action/melee/human/abort(mob/living/user, list/blackboard)
	if(blackboard[AIBLK_LEAP_TICK] == world.time)
		var/datum/behavior_tree/node/parallel/root/root = user.ai_root
		if(root && (root.path || root.move_destination))
			user.clear_ai_path()
		return
	blackboard -= AIBLK_SWING_MODIFIERS
	blackboard -= AIBLK_MELEE_PREPARED
	blackboard -= AIBLK_MELEE_APPROACH
	blackboard -= AIBLK_SNEAK_FAILS
	blackboard -= AIBLK_LEASH_TURF
	blackboard -= AIBLK_LEASH_CELL
	blackboard -= AIBLK_PATH_ATTEMPTS
	blackboard -= AIBLK_ENGAGE_AT
	. = ..()
	SEND_SIGNAL(user, COMSIG_COMBAT_TARGET_SET, FALSE)
