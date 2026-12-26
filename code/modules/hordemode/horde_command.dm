/datum/controller/subsystem/horde/proc/march_of(mob/living/marcher)
	RETURN_TYPE(/datum/horde_march)
	if(QDELETED(marcher))
		return
	for(var/datum/horde_march/march as anything in marches)
		if(march.marcher == marcher)
			return march

/datum/controller/subsystem/horde/proc/set_ai_paused(paused)
	ai_paused = paused
	for(var/datum/horde_march/march as anything in marches)
		var/datum/behavior_tree/node/parallel/root/brain = march.marcher?.ai_root
		if(paused)
			brain?.pause(AI_PAUSE_HORDE)
		else
			brain?.unpause(AI_PAUSE_HORDE)

/datum/controller/subsystem/horde/proc/set_spawning_paused(paused)
	if(paused)
		spawning_paused_at ||= world.time
		return
	if(night && spawning_paused_at)
		var/lost = world.time - spawning_paused_at
		if(night.stage_ends)
			night.stage_ends += lost
		night.next_group_at += lost
	spawning_paused_at = 0

/datum/controller/subsystem/horde/proc/command(mob/living/marcher, datum/ai_order/order)
	var/datum/horde_march/march = march_of(marcher)
	if(!march || marcher.stat == DEAD || marcher.client || !marcher.ai_root)
		return FALSE
	marcher.pet_passive = FALSE
	enlist(marcher)
	march.waypoint = null
	march.quarry = null
	marcher.ai_root.take_order(order)
	return TRUE

/datum/controller/subsystem/horde/proc/command_move(list/mob/living/marchers, turf/destination, issuer, hold = FALSE)
	. = 0
	var/list/turf/places = formation(destination, length(marchers))
	if(!length(places))
		return
	for(var/i in 1 to length(marchers))
		var/turf/place = places[min(i, length(places))]
		if(command(marchers[i], new /datum/ai_order/move(issuer, place, hold)))
			.++

/datum/controller/subsystem/horde/proc/command_attack(list/mob/living/marchers, mob/living/quarry, issuer)
	. = 0
	if(QDELETED(quarry) || quarry.stat == DEAD)
		return
	for(var/mob/living/marcher as anything in marchers)
		if(marcher != quarry && command(marcher, new /datum/ai_order/attack(issuer, quarry)))
			.++

/datum/controller/subsystem/horde/proc/release(list/mob/living/marchers)
	. = 0
	for(var/mob/living/marcher as anything in marchers)
		if(!marcher.ai_root?.order)
			continue
		qdel(marcher.ai_root.order)
		marcher.ai_cancel_actions()
		.++

/datum/controller/subsystem/horde/proc/slay(list/mob/living/marchers)
	. = 0
	for(var/mob/living/marcher as anything in marchers)
		if(QDELETED(marcher) || marcher.client || marcher.stat == DEAD)
			continue
		UnregisterSignal(marcher, COMSIG_LIVING_DEATH)
		marcher.death()
		.++

/datum/controller/subsystem/horde/proc/formation(turf/center, amount)
	. = list()
	while(isopenspace(center))
		center = GET_TURF_BELOW(center)
	if(!center)
		return
	for(var/turf/open/spot in spiral_range_turfs(6, center))
		if(isopenspace(spot) || spot.is_flooded() || spot.is_blocked_turf(TRUE))
			continue
		. += spot
		if(length(.) >= amount)
			return

/datum/controller/subsystem/horde/proc/route(list/mob/living/marchers)
	. = 0
	release(marchers)
	for(var/mob/living/marcher as anything in marchers)
		var/datum/horde_march/march = march_of(marcher)
		if(!march || march.exit)
			continue
		begin_retreat(march)
		.++

/datum/controller/subsystem/horde/proc/recall(list/mob/living/marchers)
	. = 0
	for(var/mob/living/marcher as anything in marchers)
		var/datum/horde_march/march = march_of(marcher)
		if(!march?.exit)
			continue
		rally(march)
		.++

/datum/controller/subsystem/horde/proc/send_group()
	if(!length(objectives))
		return 0
	var/datum/horde_night/source = night || forecast()
	var/pending_cost = source.pending_cost
	var/list/members = source.build_group(source.cap, INFINITY)
	source.pending_cost = pending_cost
	return spawn_group(members, pick_target(), source.ranks) ? length(members) : 0

/datum/controller/subsystem/horde/proc/retheme(datum/horde_night/tonight, datum/horde_theme/theme)
	tonight.theme = theme
	tonight.warband = null
	compose_night(tonight)
	drop_unsuited_mutator(tonight)

/datum/controller/subsystem/horde/proc/drop_unsuited_mutator(datum/horde_night/tonight)
	if(tonight.mutator && !tonight.suits(tonight.mutator))
		set_mutator(tonight, null)

/datum/controller/subsystem/horde/proc/set_mutator(datum/horde_night/tonight, datum/horde_mutator/mutator)
	tonight.mutator = mutator
	compose_night(tonight)

/datum/controller/subsystem/horde/proc/set_warband(datum/horde_night/tonight, warband)
	if(!istext(warband) || !tonight.theme.warbands?[warband])
		return
	tonight.warband = warband
	compose_night(tonight)
	drop_unsuited_mutator(tonight)

/datum/controller/subsystem/horde/proc/set_next_number(number)
	var/datum/horde_night/tonight = forecast()
	nights = number - 1
	tonight.number = number
	compose_night(tonight)

/datum/controller/subsystem/horde/proc/set_override(datum/horde_night/tonight, knob, value)
	if(isnull(value))
		tonight.overrides -= knob
	else
		tonight.overrides[knob] = value
	compose_night(tonight)

/datum/horde_march/proc/describe()
	if(marcher.ai_root?.order)
		return marcher.ai_root.order.describe()
	if(marcher.stat != CONSCIOUS)
		return "Out cold"
	if(exit)
		return "Fleeing to ([exit.x], [exit.y])"
	var/list/blackboard = marcher.ai_blackboard()
	if(!blackboard)
		return "Mindless"
	var/atom/target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!QDELETED(target))
		return "Fighting [target.name]"
	var/mob/living/lost = blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] ? blackboard[AIBLK_PURSUIT_SEEN_TARGET] : null
	if(!QDELETED(lost))
		return "Searching for [lost.name]"
	if(prey)
		return "Hunting [prey.name]"
	if(quarry)
		return "Closing on [quarry.name]"
	if(!waypoint)
		return "Awaiting orders"
	if(SShorde.within_building(marcher, objective, SShorde.yard))
		return "Searching the lodge"
	return "Marching on the lodge"

/datum/horde_march/proc/mood()
	var/datum/behavior_tree/node/parallel/root/brain = marcher.ai_root
	if(brain?.pause_sources)
		return "frozen"
	if(brain?.order)
		return brain.order.kind()
	if(marcher.stat != CONSCIOUS)
		return "down"
	if(exit)
		return "retreat"
	var/atom/target = brain?.blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!QDELETED(target))
		return "fight"
	return prey ? "hunt" : "march"
