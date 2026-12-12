#define KICK_COOLDOWN				(20 SECONDS)
#define KICK_WALLED_CHANCE			30	// target backed against a wall
#define KICK_CHOKEPOINT_CHANCE		25	// target in a doorway/corridor (2+ dense neighbors)
#define KICK_STACKED_ENEMY_CHANCE	20	// non-allied mob behind target to knock into
#define KICK_OPPORTUNISTIC_CHANCE	10	// target is off-balanced, prone, or stunned
#define KICK_EXHAUSTED_CHANCE		35	// target is fatigued - kick guarantees knockdown
#define KICK_EXHAUSTED_THRESHOLD	1 // 1 = fully exhausted, guarantees knockdown per species.dm
#define KICK_CHOKEPOINT_THRESHOLD	2	// minimum dense cardinal neighbors to count as chokepoint
#define GRAB_REACTION_BASE			20	// deciseconds; reduced by (STAINT + STAPER)
#define GRAB_REACTION_MIN			3	// floor so even maxed stats can't be frame-perfect
#define GRAB_REACTION_JITTER		2	// +/- deciseconds of randomness

#define LEAP_CHANCE_OBSTACLE	35	// % chance to leap when path is much longer than direct (railing/obstacle)
#define LEAP_CHANCE_OPEN		0
#define LEAP_MIN_DISTANCE		4		// tiles - target must be at least this far to leap
#define LEAP_MAX_DISTANCE		8		// tiles - don't leap if target is too far (waste of stamina)
#define LEAP_OBSTACLE_PATH_RATIO 1.5	// path must be at least this much longer than direct distance to count as "obstacle in the way"
#define LEAP_STAMINA_RESERVE	0.5	// require at least this much stamina headroom (0-1, fraction of max)
#define LEAP_COOLDOWN			(10 SECONDS)
#define LEAP_WALK_RANGE			2		// without run, 2 tiles

#define THROW_WINDUP_TIME (0.7 SECONDS)
#define THROW_MAX_DIST 7
#define THROW_MIN_DIST 2

/// Whether this NPC wants to kick its adjacent target now: grab reaction, chokepoint, or (INT 8+) a tactical opening.
/mob/living/proc/npc_kick_wanted(mob/living/target)
	if(!target || QDELETED(target))
		return FALSE
	if(!Adjacent(target))
		return FALSE
	if(incapacitated(ignore_restraints = TRUE) || is_carried() || is_legbound())
		return FALSE
	if(IsOffBalanced())
		return FALSE
	if(get_num_legs() < 2)
		return FALSE
	// Don't kick a downed target you cruel bastard
	if(!(target.mobility_flags & MOBILITY_STAND))
		return FALSE

	var/next_kick = ai_bb_get(AIBLK_KICK_COOLDOWN)
	if(next_kick && world.time < next_kick)
		return FALSE

	// Shared technique cooldown prevents kick/feint/special from chaining back-to-back.
	var/next_technique = ai_bb_get(AIBLK_HUMAN_NPC_TECHNIQUE_CD)
	if(next_technique && world.time < next_technique)
		return FALSE

	var/turf/target_turf = get_turf(target)
	var/kick_dir = get_dir(src, target)
	var/should_kick = FALSE

	// Situation 0: Being passive-grabbed - instinctive self-preservation. Skill-gated
	// reaction delay so a dim goblin (low INT+PER) is slow to respond; sharp NPCs react fast.
	var/mob/stored_grabber = ai_bb_get(AIBLK_GRAB_REACTION_GRABBER)
	if(pulledby == target && pulledby.grab_state < GRAB_AGGRESSIVE)
		if(stored_grabber != pulledby)
			// Newly grabbed (or grabber changed) - roll a fresh reaction timer.
			var/reaction_delay = max(GRAB_REACTION_MIN, GRAB_REACTION_BASE - (STAINT + STAPER))
			reaction_delay += rand(-GRAB_REACTION_JITTER, GRAB_REACTION_JITTER)
			ai_bb_set(AIBLK_GRAB_REACTION_AT, world.time + reaction_delay)
			ai_bb_set(AIBLK_GRAB_REACTION_GRABBER, pulledby)
		else if(world.time >= ai_bb_get(AIBLK_GRAB_REACTION_AT))
			should_kick = TRUE
	else if(stored_grabber)
		// No longer grabbed - clear so next grab gets a fresh roll.
		ai_bb_clear(AIBLK_GRAB_REACTION_AT)
		ai_bb_clear(AIBLK_GRAB_REACTION_GRABBER)

	// Situation 1: Chokepoint - target in a doorway/corridor (instinctive, no INT gate)
	var/dense_neighbors = 0
	for(var/dir in GLOB.cardinals)
		var/turf/T = get_step(target_turf, dir)
		if(!T || T.density)
			dense_neighbors++
			continue
		for(var/obj/structure/S in T)
			if(S.density)
				dense_neighbors++
				break
	if(dense_neighbors >= KICK_CHOKEPOINT_THRESHOLD && prob(KICK_CHOKEPOINT_CHANCE))
		should_kick = TRUE

	// Situation 2+: Tactical kicks require INT 8+
	var/turf/behind_target = get_step(target_turf, kick_dir)
	if(!should_kick && STAINT >= 8)
		// Target against a wall
		var/walled = FALSE
		if(!behind_target || behind_target.density)
			walled = TRUE
		else
			for(var/obj/structure/S in behind_target)
				if(S.density)
					walled = TRUE
					break
		if(walled && AI_INT_SCALE_PROB(src, KICK_WALLED_CHANCE))
			should_kick = TRUE

		// Two non-allied enemies stacked - kick one into the other
		if(!should_kick && behind_target && !behind_target.density)
			for(var/mob/living/M in behind_target)
				if(M == src)
					continue
				if(faction_check_mob(M))
					continue
				if(AI_INT_SCALE_PROB(src, KICK_STACKED_ENEMY_CHANCE))
					should_kick = TRUE
					break

		// Opportunistic - target is vulnerable (prone handled by the global gate above)
		if(!should_kick)
			if(target.IsOffBalanced() || target.IsStun())
				if(AI_INT_SCALE_PROB(src, KICK_OPPORTUNISTIC_CHANCE))
					should_kick = TRUE

		// Target is exhausted
		if(!should_kick)
			if(target.stamina >= target.max_stamina * KICK_EXHAUSTED_THRESHOLD)
				if(AI_INT_SCALE_PROB(src, KICK_EXHAUSTED_CHANCE))
					should_kick = TRUE

	return should_kick

/// Kicks the target and starts the kick and technique cooldowns; FALSE when the kick could not happen.
/mob/living/proc/npc_kick_perform(mob/living/target)
	if(!target || QDELETED(target) || !Adjacent(target))
		return FALSE
	if(incapacitated(ignore_restraints = TRUE) || is_carried() || is_legbound())
		return FALSE
	if(!can_kick(target, do_message = FALSE))
		return FALSE

	// Aim low when prone - kick at feet/legs
	if(!(mobility_flags & MOBILITY_STAND))
		aimheight_change(rand(1, 4))

	var/kick_cd = npc_technique_cd(src, KICK_COOLDOWN)
	ai_bb_set(AIBLK_KICK_COOLDOWN, world.time + kick_cd)
	ai_bb_set(AIBLK_HUMAN_NPC_TECHNIQUE_CD, world.time + 3 SECONDS)
	propagate_technique_cd(src, target, AIBLK_KICK_COOLDOWN, world.time + kick_cd)
	// Kick is a committed action; block the next melee swing briefly so they don't immediately
	// combo into a full attack right after.
	if(next_click < world.time + 1.2 SECONDS)
		next_click = world.time + 1.2 SECONDS

	var/old_mmb = mmb_intent
	mmb_intent = new INTENT_KICK(src)
	try_kick(target)
	QDEL_NULL(mmb_intent)
	mmb_intent = old_mmb

	AI_THINK(src, "KICK: kicked [target]!")
	return TRUE

/// Whether this NPC wants to leap at its target: 4-8 tiles away, stamina to spare, and a structure or a long detour in the way.
/mob/living/carbon/human/proc/npc_leap_wanted(mob/living/target, list/current_path)
	if(!target || QDELETED(target))
		return FALSE
	if(world.time < ai_bb_get(AIBLK_HUMAN_NPC_JUMP_COOLDOWN))
		return FALSE
	if(!(mobility_flags & MOBILITY_STAND))
		return FALSE
	if(IsOffBalanced() || legcuffed)
		return FALSE
	if(pulledby)
		return FALSE
	if(get_num_legs() < 2)
		return FALSE
	if(istype(get_turf(src), /turf/open/water))
		return FALSE
	// Stamina gate — don't burn ourselves out
	if(stamina > max_stamina * (1 - LEAP_STAMINA_RESERVE))
		return FALSE
	var/distance = get_dist(src, target)
	if(distance < LEAP_MIN_DISTANCE || distance > LEAP_MAX_DISTANCE)
		return FALSE
	if(target.z != z && !HAS_TRAIT(src, TRAIT_ZJUMP))
		return FALSE
	// Only fences, railings and dense structures count; mobs in the way don't (no leaping over allies).
	var/has_obstacle = npc_leap_has_structural_obstacle(target) || length(current_path) >= distance * LEAP_OBSTACLE_PATH_RATIO
	return prob(has_obstacle ? LEAP_CHANCE_OBSTACLE : LEAP_CHANCE_OPEN)

/mob/living/carbon/human/proc/npc_leap_has_structural_obstacle(atom/target)
	var/turf/our_turf = get_turf(src)
	var/turf/their_turf = get_turf(target)
	if(!our_turf || !their_turf || our_turf.z != their_turf.z)
		return FALSE
	var/list/line = getline(our_turf, their_turf)
	if(length(line) <= 2) // adjacent — nothing in between
		return FALSE
	for(var/i in 2 to length(line) - 1) // skip the endpoints
		var/turf/T = line[i]
		if(!T)
			continue
		if(T.density)
			return TRUE
		for(var/obj/structure/S in T)
			if(S.density)
				return TRUE
	return FALSE

/// Leaps beside the target; FALSE when there is no clear landing or the jump failed. Callers check that the pawn may move.
/mob/living/carbon/human/proc/npc_leap_perform(mob/living/target)
	if(!target || QDELETED(target))
		return FALSE
	// Prefer a turf adjacent to the target so we land in melee range, not on top
	var/turf/dest = get_step_towards(target, src)
	if(!dest || dest.density || !dest.can_traverse_safely(src))
		dest = get_turf(target)
	if(!dest || dest.density)
		return FALSE
	// A wall or dense structure on the line would just stop the jump, wasting stamina and cooldown.
	var/turf/our_turf = get_turf(src)
	if(our_turf && our_turf.z == dest.z)
		var/list/leap_line = getline(our_turf, dest)
		for(var/i in 2 to length(leap_line) - 1)
			var/turf/T = leap_line[i]
			if(!T)
				continue
			if(T.density)
				return FALSE
			for(var/obj/structure/S in T)
				if(S.density)
					return FALSE

	var/datum/intent/old_mmb = mmb_intent
	var/datum/intent/old_used = used_intent
	var/old_m_intent = m_intent
	mmb_intent = new /datum/intent/jump(src)
	used_intent = mmb_intent
	// Run for full 3-tile range if the gap is wide enough
	if(get_dist(src, dest) > LEAP_WALK_RANGE)
		m_intent = MOVE_INTENT_RUN
	emote("battlecry", forced = TRUE)
	var/jumped = jump_action(dest)
	QDEL_NULL(mmb_intent)
	mmb_intent = old_mmb
	used_intent = old_used
	m_intent = old_m_intent

	ai_bb_set(AIBLK_HUMAN_NPC_JUMP_COOLDOWN, world.time + LEAP_COOLDOWN)
	return jumped

/// Whether this NPC should shout for allies: a target, conscious, at most one scan per 5 seconds, and an AI human ally in view.
/mob/living/proc/npc_help_wanted()
	if(!ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET))
		return FALSE
	var/next_call = ai_bb_get(AIBLK_CALL_FOR_HELP_COOLDOWN)
	if(next_call && world.time < next_call)
		return FALSE
	if(stat != CONSCIOUS)
		return FALSE
	ai_bb_set(AIBLK_CALL_FOR_HELP_COOLDOWN, world.time + 5 SECONDS)
	for(var/mob/living/carbon/human/ally in view(9, src))
		if(ally == src)
			continue
		if(ally.has_ai_brain())
			return TRUE
	return FALSE

/// Shouts for aid and points allies in view at the current target; FALSE when unconscious.
/mob/living/proc/npc_call_for_help(atom/current_target)
	if(stat != CONSCIOUS)
		return FALSE
	emote("scream")
	visible_message(span_danger("[src] shouts for aid!"))
	for(var/mob/living/carbon/human/ally in view(9, src))
		if(ally == src)
			continue
		if(!ally.has_ai_brain())
			continue
		if(!faction_check_mob(ally, FALSE))
			continue
		if(ally.ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET) == current_target)
			continue
		var/datum/component/ai_aggro_system/aggro_comp = ally.GetComponent(/datum/component/ai_aggro_system)
		if(aggro_comp)
			aggro_comp.add_threat_to_mob_capped(current_target, AGGRO_CALL_FOR_HELP_THREAT, AGGRO_CALL_FOR_HELP_THREAT)
			continue
		if(!ally.ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET))
			ally.ai_bb_set(AIBLK_BASIC_MOB_CURRENT_TARGET, current_target)
			ally.ai_wake_for_combat()
			ally.ai_cancel_actions()
	return TRUE

/// The throwable this NPC would throw at its target now: 2-7 tiles, in sight, and not already mid-throw.
/mob/living/proc/npc_throwable_wanted(mob/living/target)
	if(!target)
		return null
	var/obj/item/held = ai_bb_get(AIBLK_HELD_CONSUMABLE)
	if(held)
		// A throw already winding up has to stay planned, or the next plan drops it before it is loosed.
		return ai_bb_get(AIBLK_THROW_WINDUP_UNTIL) ? held : null
	var/datum/component/ai_inventory_manager/inv = GetComponent(/datum/component/ai_inventory_manager)
	if(!inv)
		return null
	var/obj/item/throwingknife = inv.get_item(AI_ITEM_THROWING)
	if(!throwingknife)
		return null
	var/dist = get_dist(src, target)
	if(dist > THROW_MAX_DIST || dist < THROW_MIN_DIST)
		return null
	if(!can_see(src, target, THROW_MAX_DIST))
		return null
	return throwingknife

/// One step of a throw: null to fail, a world.time to come back at while winding up, or TRUE once thrown.
/mob/living/proc/npc_throwable_step(obj/item/throwingknife, mob/living/target)
	ai_bb_set(AIBLK_HELD_CONSUMABLE, throwingknife)
	if(!throwingknife)
		return null
	if(!target || QDELETED(target))
		return null
	if(incapacitated())
		return null
	var/dist = get_dist(src, target)
	if(dist > throwingknife.throw_range || dist < THROW_MIN_DIST)
		return null
	if(!can_see(src, target, throwingknife.throw_range))
		return null
	face_atom(target)
	var/datum/component/ai_inventory_manager/inv = GetComponent(/datum/component/ai_inventory_manager)
	var/windup_until = ai_bb_get(AIBLK_THROW_WINDUP_UNTIL)
	if(!windup_until)
		var/obj/item/usable = inv?.draw_usable_item(throwingknife, AI_ITEM_THROWING)
		if(!usable)
			return null
		ai_bb_set(AIBLK_HELD_CONSUMABLE, usable)
		ai_bb_set(AIBLK_THROW_WINDUP_UNTIL, world.time + THROW_WINDUP_TIME)
		return world.time + THROW_WINDUP_TIME
	if(world.time < windup_until)
		return windup_until
	var/obj/item/in_hand = get_active_held_item()
	if(!istype(in_hand) || !(in_hand.flags_ai_inventory & AI_ITEM_THROWING))
		return null // lost the throwable mid-windup, bail and restore
	throw_item(get_turf(target))
	return TRUE

/// Ends a throw, win or lose: clears the throw keys and puts the hands back as they were.
/mob/living/proc/npc_throwable_finish()
	ai_bb_clear(AIBLK_HELD_CONSUMABLE)
	ai_bb_clear(AIBLK_THROW_WINDUP_UNTIL)
	var/datum/component/ai_inventory_manager/inv = GetComponent(/datum/component/ai_inventory_manager)
	inv?.restore_hands()

#undef KICK_COOLDOWN
#undef KICK_WALLED_CHANCE
#undef KICK_CHOKEPOINT_CHANCE
#undef KICK_STACKED_ENEMY_CHANCE
#undef KICK_OPPORTUNISTIC_CHANCE
#undef KICK_EXHAUSTED_CHANCE
#undef KICK_EXHAUSTED_THRESHOLD
#undef KICK_CHOKEPOINT_THRESHOLD
#undef GRAB_REACTION_BASE
#undef GRAB_REACTION_MIN
#undef GRAB_REACTION_JITTER
#undef LEAP_CHANCE_OBSTACLE
#undef LEAP_CHANCE_OPEN
#undef LEAP_MIN_DISTANCE
#undef LEAP_MAX_DISTANCE
#undef LEAP_OBSTACLE_PATH_RATIO
#undef LEAP_STAMINA_RESERVE
#undef LEAP_COOLDOWN
#undef LEAP_WALK_RANGE
#undef THROW_WINDUP_TIME
#undef THROW_MAX_DIST
#undef THROW_MIN_DIST

/proc/npc_technique_cd(mob/living/user, base_cd)
	if(HAS_TRAIT(user, TRAIT_CONJURED_SUMMON))
		return base_cd / 1.5
	return base_cd

/proc/propagate_technique_cd(mob/living/user, atom/target, bb_key, cd_end, specialcd_duration = 0)
	if(!target)
		return
	for(var/mob/living/carbon/human/ally in view(5, user))
		if(ally == user || ally.client || ally.stat == DEAD)
			continue
		if(!ally.npc_shares_technique_cd())
			continue
		if(ally.ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET) != target)
			continue
		if(bb_key)
			ally.ai_bb_set(bb_key, max(ally.ai_bb_get(bb_key) || 0, cd_end))
		if(specialcd_duration)
			ally.apply_status_effect(/datum/status_effect/debuff/specialcd, specialcd_duration)

/mob/living/carbon/human/proc/npc_shares_technique_cd()
	return istype(ai_root?.possessed_tree, /datum/behavior_tree/node/selector/human_npc_tree)
