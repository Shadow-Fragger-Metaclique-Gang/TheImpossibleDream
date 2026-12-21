/datum/behavior_tree/node/parallel/root
	var/datum/ai_order/order
	var/mob/living/ordered_target
	var/pause_sources = NONE

/datum/behavior_tree/node/parallel/root/proc/pause(source)
	pause_sources |= source
	if(ai_status)
		set_ai_status(AI_STATUS_OFF)

/datum/behavior_tree/node/parallel/root/proc/unpause(source)
	pause_sources &= ~source
	if(!pause_sources && ai_status)
		reset_ai_status()

/datum/behavior_tree/node/parallel/root/proc/order_locks(key)
	return ordered_target && (key == AIBLK_BASIC_MOB_CURRENT_TARGET || key == AIBLK_HIGHEST_THREAT_MOB)

/datum/behavior_tree/node/parallel/root/proc/take_order(datum/ai_order/new_order)
	QDEL_NULL(order)
	pawn.stop_all_doing()
	pawn.ai_calm_down()
	pawn.post = null
	forget_errands()
	order = new_order
	new_order.brain = src
	new_order.begin()
	if(ai_status)
		reset_ai_status()

/datum/behavior_tree/node/parallel/root/proc/forget_errands()
	var/static/list/errands = list(
		AIBLK_WANDER_POINT,
		AIBLK_TRAVEL_DESTINATION,
		AIBLK_FOLLOW_TARGET,
		AIBLK_BASIC_MOB_REINFORCEMENT_TARGET,
		AIBLK_BASIC_MOB_CORPSE_TARGET,
		AIBLK_BASIC_MOB_FOOD_TARGET,
		AIBLK_BASIC_MOB_COCOON_TARGET,
		AIBLK_LOOT_TARGET,
		AIBLK_ARCHER_NPC_TARGET_ARROW,
		AIBLK_BASIC_MOB_FLEEING,
	)
	var/static/list/recollections = list(
		AIBLK_UTIL_CHOICE,
		AIBLK_RELOADING,
		AIBLK_SNEAK_FAILS,
		AIBLK_PURSUIT_SEEN_TARGET,
		AIBLK_PURSUIT_LAST_SEEN_AT,
		AIBLK_PURSUIT_LAST_KNOWN_LOC,
		AIBLK_PURSUIT_LOST_AT,
		AIBLK_PURSUIT_SEARCH_FROM,
		AIBLK_PURSUIT_SEARCH_AT,
		AIBLK_PURSUIT_HOLD,
	)
	for(var/key in errands)
		clear_blackboard_key(key)
	for(var/key in recollections)
		blackboard -= key

/datum/behavior_tree/node/parallel/root/proc/passes_think_gate()
	var/datum/behavior_tree/node/sequence/main/main_sequence = main_node
	var/datum/behavior_tree/node/think_gate = main_sequence.my_nodes[1]
	return think_gate.evaluate(pawn, target, blackboard) == NODE_SUCCESS

/mob/living/proc/tends_itself()
	return FALSE

/mob/living/carbon/human/tends_itself()
	var/list/blackboard = ai_root.blackboard
	var/seconds_per_tick = BT_THINK_INTERVAL * 0.1
	if(npc_break_restraints_wanted(seconds_per_tick))
		npc_struggle_if_ready(blackboard)
		return TRUE
	if(!doing && npc_resist_wanted(blackboard[AIBLK_RESISTING]))
		INVOKE_ASYNC(src, PROC_REF(npc_run_resist))
	if(!npc_stand_wanted(seconds_per_tick))
		return FALSE
	if(!doing)
		INVOKE_ASYNC(src, TYPE_PROC_REF(/mob/living, stand_up))
	return TRUE

/datum/ai_order
	var/datum/behavior_tree/node/parallel/root/brain
	var/issuer

/datum/ai_order/New(new_issuer)
	issuer = new_issuer

/datum/ai_order/Destroy()
	if(brain?.order == src)
		brain.order = null
	brain = null
	return ..()

/datum/ai_order/proc/begin()
	return

/datum/ai_order/proc/steer()
	return FALSE

/datum/ai_order/proc/describe()
	return "Obeying"

/datum/ai_order/proc/kind()
	return "order"

/datum/ai_order/move
	var/turf/destination
	var/holds = FALSE
	var/arrived = FALSE
	var/turf/last_turf
	var/still_since = 0
	var/steered_at = 0

/datum/ai_order/move/New(new_issuer, turf/new_destination, new_holds = FALSE)
	. = ..()
	destination = new_destination
	holds = new_holds

/datum/ai_order/move/begin()
	brain.scavenge_barred = TRUE
	still_since = world.time

/datum/ai_order/move/describe()
	var/place = "([destination.x], [destination.y], [destination.z])"
	if(arrived)
		return "Holding [place]"
	return stalled() ? "Finding no way to [place]" : "Moving to [place]"

/datum/ai_order/move/kind()
	return arrived ? "hold" : "move"

/datum/ai_order/move/proc/stalled(patience = 10 SECONDS)
	return world.time - still_since > patience

/datum/ai_order/move/steer()
	var/mob/living/walker = brain.pawn
	if(arrived)
		if(!strayed(walker))
			return FALSE
		arrived = FALSE
		still_since = world.time
		brain.cancel_actions()
	if(world.time - steered_at > 2 SECONDS)
		still_since = world.time
	steered_at = world.time
	if(!brain.passes_think_gate() || walker.tends_itself())
		return TRUE
	var/turf/here = get_turf(walker)
	if(here != last_turf)
		last_turf = here
		still_since = world.time
	if(!reached(here))
		if(brain.move_destination != destination || !length(brain.path))
			walker.set_ai_path_to(destination)
		return TRUE
	walker.clear_ai_path()
	if(holds)
		arrived = TRUE
	else
		qdel(src)
	return TRUE

/datum/ai_order/move/proc/reached(turf/here)
	if(here == destination)
		return TRUE
	if(here.z != destination.z)
		return FALSE
	var/distance = get_dist(here, destination)
	return (distance <= 1 && destination.is_blocked_turf()) || (distance <= AI_ORDER_SLACK && stalled())

/datum/ai_order/move/proc/strayed(mob/living/walker)
	var/list/blackboard = brain.blackboard
	if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] || blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] || blackboard[AIBLK_MOB_EQUIP_TARGET])
		return FALSE
	return walker.z != destination.z || get_dist(walker, destination) > AI_ORDER_SLACK

/datum/ai_order/attack
	var/mob/living/quarry

/datum/ai_order/attack/New(new_issuer, mob/living/new_quarry)
	. = ..()
	quarry = new_quarry

/datum/ai_order/attack/begin()
	brain.ordered_target = quarry
	brain.scavenge_barred = TRUE
	brain.pawn.cmode = TRUE
	RegisterSignal(quarry, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING), PROC_REF(on_quarry_lost))
	press()

/datum/ai_order/attack/Destroy()
	if(quarry)
		UnregisterSignal(quarry, list(COMSIG_LIVING_DEATH, COMSIG_PARENT_QDELETING))
	quarry = null
	if(brain?.ordered_target)
		brain.ordered_target = null
		if(!QDELETED(brain))
			brain.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
			brain.clear_blackboard_key(AIBLK_HIGHEST_THREAT_MOB)
			brain.cancel_actions()
	return ..()

/datum/ai_order/attack/proc/on_quarry_lost(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/ai_order/attack/proc/press()
	var/list/blackboard = brain.blackboard
	if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] != quarry)
		brain.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, quarry)
	if(blackboard[AIBLK_HIGHEST_THREAT_MOB] != quarry)
		brain.set_blackboard_key(AIBLK_HIGHEST_THREAT_MOB, quarry)
	if(blackboard[AIBLK_BASIC_MOB_FLEEING])
		brain.clear_blackboard_key(AIBLK_BASIC_MOB_FLEEING)

/datum/ai_order/attack/steer()
	press()
	return FALSE

/datum/ai_order/attack/describe()
	return "Attacking [quarry.real_name || quarry.name]"

/datum/ai_order/attack/kind()
	return "attack"
