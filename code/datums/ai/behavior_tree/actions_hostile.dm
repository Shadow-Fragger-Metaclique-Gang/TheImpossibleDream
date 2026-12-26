GLOBAL_LIST_INIT(find_and_set_interested_atoms, typecacheof(list(/obj/item, /mob/living, /turf, /obj/structure)))

/datum/behavior_tree/node
	var/movement_tree_type = /datum/behavior_tree/node/sequence/movement_tree

/datum/behavior_tree/node/decorator/service/aggro_scan
	interval = 0

/datum/behavior_tree/node/decorator/service/aggro_scan/evaluate(mob/living/npc, atom/target, list/blackboard)
	var/atom/previous_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(service_tick(npc, blackboard))
		return NODE_SUCCESS
	var/atom/new_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(!new_target || new_target == previous_target)
		return child.evaluate(npc, target, blackboard)
	blackboard[AIBLK_TARGET_UNTHOUGHT] = TRUE
	. = child.evaluate(npc, target, blackboard)
	blackboard -= AIBLK_TARGET_UNTHOUGHT

/datum/behavior_tree/node/decorator/service/aggro_scan/service_tick(mob/living/npc, list/blackboard)
	npc.ai_root?.possessed_tree?.before_scan(npc, blackboard)
	npc.ai_root?.refresh_target_memory()
	if(npc.ai_root?.ordered_target)
		return FALSE
	if((blackboard[AIBLK_SCAN_READY_AT] || 0) > world.time)
		npc.ai_root.note_queued_behavior(FALSE)
		return FALSE
	var/datum/behavior_tree/node/parallel/root/root = npc.ai_root
	if(root.possessed_tree?.scan_blocked(npc, blackboard))
		return FALSE
	root.note_queued_behavior(TRUE)
	var/result = find_aggro_target(npc, root, blackboard)
	blackboard[AIBLK_SCAN_READY_AT] = world.time + 2 SECONDS
	blackboard[AIBLK_SCANNED] = TRUE
	if(result != NODE_SUCCESS || QDELETED(npc))
		return FALSE
	npc.cmode = TRUE
	root.cancel_actions()
	return TRUE

/datum/behavior_tree/node/decorator/service/aggro_scan/proc/find_aggro_target(mob/living/living_mob, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!targetting_datum)
		CRASH("No target datum was supplied in the blackboard for [living_mob]")

	var/mob/living/commanded_target = blackboard[AIBLK_CURRENT_PET_TARGET]
	if(commanded_target)
		if(!QDELETED(commanded_target) && !commanded_target.stat && targetting_datum.can_attack(living_mob, commanded_target))
			if(commanded_target == blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
				return NODE_FAILURE
			root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, commanded_target)
			return NODE_SUCCESS
		root.clear_blackboard_key(AIBLK_CURRENT_PET_TARGET)
		if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] == commanded_target)
			root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)

	var/mob/current_target = blackboard[AIBLK_HIGHEST_THREAT_MOB]
	if(current_target && isliving(current_target))
		var/mob/living/living_target = current_target
		if(QDELETED(living_target) || living_target.stat == DEAD)
			root.clear_blackboard_key(AIBLK_HIGHEST_THREAT_MOB)
			root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
			current_target = null
		else
			var/bashing_toward = blackboard[AIBLK_OBSTACLE_BASH_TARGET] == current_target && world.time < (blackboard[AIBLK_OBSTACLE_BASH_UNTIL] || 0)
			if(!bashing_toward && (!targetting_datum.can_attack(living_mob, current_target) || !root.target_tracked(current_target)))
				root.clear_blackboard_key(AIBLK_HIGHEST_THREAT_MOB)
				current_target = null

	if(current_target)
		if(current_target == blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
			return NODE_FAILURE
		root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, current_target)
		return NODE_SUCCESS

	root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(living_mob.pet_passive)
		return NODE_FAILURE
	return scan_for_new_targets(living_mob, root, blackboard, targetting_datum)

/datum/behavior_tree/node/decorator/service/aggro_scan/proc/scan_for_new_targets(mob/living/living_mob, datum/behavior_tree/node/parallel/root/root, list/blackboard, datum/targetting_datum/targetting_datum)
	var/aggro_range = blackboard[AIBLK_AGGRO_RANGE] || 9
	var/list/potential_targets = viewers(aggro_range, living_mob) - living_mob
	living_mob.npc_add_level_targets(potential_targets, aggro_range)
	if(living_mob.scent_range)
		for(var/mob/living/near in SSspatial_grid.living_mobs_in_square(get_turf(living_mob), living_mob.scent_range))
			if(near != living_mob && isturf(near.loc))
				potential_targets |= near
	if(!length(potential_targets))
		return NODE_FAILURE

	var/list/filtered_targets = list()
	var/list/client_targets = list()
	var/list/ally_focus = list()
	var/low_hp = (living_mob.health <= living_mob.maxHealth * 0.5)
	for(var/mob/living/candidate in potential_targets)
		if(QDELETED(candidate) || candidate.stat == DEAD)
			continue
		if(HAS_TRAIT(candidate, TRAIT_RUN_FOR_IT))
			continue
		if(!targetting_datum.can_attack(living_mob, candidate))
			if(candidate.has_ai_brain() && living_mob.faction_check_mob(candidate, FALSE))
				var/atom/ally_target = candidate.ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET)
				if(ally_target)
					ally_focus[ally_target] += 1
			continue
		if(!living_mob.npc_smells(candidate))
			if(candidate.hidden_from(living_mob) && !living_mob.npc_detect_sneak(candidate, low_hp ? 30 : 0))
				continue
			if(!living_mob.npc_notices(candidate))
				continue
		filtered_targets += candidate
		if(candidate.client)
			client_targets += candidate

	if(!length(filtered_targets))
		return NODE_FAILURE

	var/mob/living/chosen_target = pick_spread_target(living_mob, length(client_targets) ? client_targets : filtered_targets, ally_focus)
	if(!chosen_target)
		chosen_target = pick(filtered_targets)

	var/datum/component/ai_aggro_system/aggro_comp = living_mob.GetComponent(/datum/component/ai_aggro_system)
	if(aggro_comp)
		aggro_comp.add_threat_to_mob_capped(chosen_target, 15, 15)
		aggro_comp.add_threat_to_mob(chosen_target, 3)

	var/mob/highest_threat = blackboard[AIBLK_HIGHEST_THREAT_MOB]
	if(QDELETED(highest_threat) || (highest_threat && highest_threat.stat == DEAD))
		root.clear_blackboard_key(AIBLK_HIGHEST_THREAT_MOB)
		root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
		highest_threat = null

	if(highest_threat && root.target_tracked(highest_threat))
		root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, highest_threat)
		return NODE_RUNNING
	if(QDELETED(chosen_target))
		return NODE_FAILURE
	root.note_sighting(chosen_target)
	root.set_blackboard_key(AIBLK_HIGHEST_THREAT_MOB, chosen_target)
	root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, chosen_target)
	return NODE_SUCCESS

/datum/behavior_tree/node/decorator/service/aggro_scan/proc/pick_spread_target(mob/living/living_mob, list/candidates, list/ally_focus)
	if(!length(candidates))
		return null
	if(length(candidates) == 1)
		return candidates[1]
	var/crowd_penalty = living_mob.contract_spawned ? AGGRO_CROWD_PENALTY_WARBAND : AGGRO_CROWD_PENALTY_BASE
	var/list/weights = list()
	for(var/mob/living/candidate as anything in candidates)
		var/weight = max(AGGRO_PICK_WEIGHT_MIN, AGGRO_PICK_WEIGHT_BASE - (get_flat_dist(living_mob, candidate) * AGGRO_PICK_DISTANCE_FALLOFF))
		var/crowd = ally_focus[candidate]
		if(crowd)
			weight = weight / (1 + (crowd * crowd_penalty))
		weights[candidate] = max(1, round(weight))
	return pickweight(weights)

/datum/behavior_tree/node/decorator/service/retaliate_scan
	var/vision_range = 9
	var/fleeing_only = FALSE

/datum/behavior_tree/node/decorator/service/retaliate_scan/nearest
	fleeing_only = TRUE

/datum/behavior_tree/node/decorator/service/retaliate_scan/evaluate(mob/living/npc, atom/target, list/blackboard)
	service_tick(npc, blackboard)
	return child.evaluate(npc, target, blackboard)

/datum/behavior_tree/node/decorator/service/retaliate_scan/service_tick(mob/living/npc, list/blackboard)
	if(npc.ai_root.ordered_target)
		return FALSE
	if(fleeing_only && !blackboard[AIBLK_BASIC_MOB_FLEEING])
		return FALSE
	if((blackboard[AIBLK_RETALIATE_READY_AT] || 0) > world.time)
		npc.ai_root.note_queued_behavior(FALSE)
		return FALSE
	npc.ai_root.note_queued_behavior(TRUE)
	blackboard[AIBLK_RETALIATE_READY_AT] = world.time + 2 SECONDS
	retaliate(npc, npc.ai_root, blackboard)
	return FALSE

/datum/behavior_tree/node/decorator/service/retaliate_scan/proc/retaliate(mob/living/npc, datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!targetting_datum)
		CRASH("No target datum was supplied in the blackboard for [npc]")
	var/mob/living/targetted = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(blackboard[AIBLK_BASIC_MOB_TAMED] && !QDELETED(targetted) && prob(23))
		npc.visible_message(span_notice("[npc] calms down."))
		root.clear_blackboard_key(AIBLK_BASIC_MOB_RETALIATE_LIST)
		root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
		root.cancel_actions()
		return
	var/list/shitlist = blackboard[AIBLK_BASIC_MOB_RETALIATE_LIST]
	if(!length(shitlist))
		return
	if(!QDELETED(targetted) && (locate(targetted) in shitlist) && targetting_datum.can_attack(npc, targetted, vision_range) && root.target_tracked(targetted))
		return
	var/list/enemies = list()
	var/grudges = 0
	for(var/mob/living/living_target in shitlist)
		if(living_target.hidden_from(npc))
			continue
		if(!npc.npc_detect_sneak(living_target, (npc.health <= npc.maxHealth * 0.5) ? 30 : 0))
			continue
		if(!targetting_datum.can_attack(npc, living_target))
			continue
		grudges++
		if(npc.npc_perceives(living_target, vision_range))
			enemies += living_target
	if(!length(enemies))
		if(!grudges)
			root.clear_blackboard_key(AIBLK_BASIC_MOB_RETALIATE_LIST)
		root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
		return
	var/atom/new_target = pick_target(npc, enemies)
	root.note_sighting(new_target)
	root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET, new_target)
	var/atom/hiding = targetting_datum.find_hidden_mobs(npc, new_target)
	if(hiding)
		root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, hiding)

/datum/behavior_tree/node/decorator/service/retaliate_scan/proc/pick_target(mob/living/npc, list/enemies)
	return pick(enemies)

/datum/behavior_tree/node/decorator/service/retaliate_scan/nearest/pick_target(mob/living/npc, list/enemies)
	return get_closest_atom(/atom, enemies, get_turf(npc))

/bt_action/self_recovery
	interruptible = FALSE
	var/heal_message = "'s wounds begin to knit and mend."
	var/bleed_clot = 0.02
	var/brute_heal = 0.10

/bt_action/self_recovery/animal
	heal_message = " licks their wounds."

/bt_action/self_recovery/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_RECOVERING])
		return NODE_RUNNING
	var/turf/current_turf = get_turf(user)
	if(user.doing || blackboard[AIBLK_BASIC_MOB_FLEEING] || !user.get_bleed_rate() || !user.getBruteLoss() || !current_turf?.can_traverse_safely(user))
		return NODE_FAILURE
	if((blackboard[AIBLK_RECOVER_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	blackboard[AIBLK_RECOVERING] = TRUE
	INVOKE_ASYNC(src, PROC_REF(recuperate), user)
	return NODE_RUNNING

/bt_action/self_recovery/proc/recuperate(mob/living/simple_animal/user)
	if(!QDELETED(user) && !user.doing)
		var/max_hp = user.maxHealth
		user.visible_message(span_danger("[user][heal_message]"))
		if(do_after(user, 8 SECONDS, target = user))
			user.bleed_rate = clamp(user.bleed_rate - (max_hp * bleed_clot), 0, max_hp)
			user.adjustBruteLoss(max_hp * -brute_heal)
			user.health = clamp(user.health, 0, max_hp)
			user.adjust_fire_stacks(-1)
			user.blood_volume += user.blood_volume + 5
			user.blood_volume = clamp(user.blood_volume, 0, BLOOD_VOLUME_NORMAL)
	if(QDELETED(user) || !user.ai_root)
		return
	user.ai_root.blackboard -= AIBLK_RECOVERING
	user.ai_root.blackboard[AIBLK_RECOVER_READY_AT] = world.time + 2 SECONDS

/bt_action/idle_walk
	idle = TRUE

/bt_action/idle_walk/evaluate(mob/living/user, atom/target, list/blackboard)
	if(!user.ai_root.idle_blocked())
		user.ai_root.idle_step()
	return NODE_RUNNING

/datum/behavior_tree/node/parallel/root/proc/idle_step()
	if(QDELETED(pawn) || pawn.stat >= UNCONSCIOUS)
		return
	idle_glance()
	if(!idle_walk_chance)
		return
	if(blackboard[AIBLK_BASIC_MOB_FOOD_TARGET])
		return
	var/mob/living/simple_animal/simple_mob = pawn
	if(istype(simple_mob) && simple_mob.binded)
		return
	if(pawn.doing)
		return
	if(prob(idle_walk_chance) && (pawn.mobility_flags & MOBILITY_MOVE) && isturf(pawn.loc) && !pawn.pulledby)
		var/turf/target_turf = get_step(pawn, pick(GLOB.alldirs))
		if(target_turf?.can_traverse_safely(pawn))
			step_towards(pawn, target_turf)

/datum/behavior_tree/node/action/self_recovery
	my_action = /bt_action/self_recovery

/datum/behavior_tree/node/action/self_recovery/animal
	my_action = /bt_action/self_recovery/animal

/datum/behavior_tree/node/action/idle_walk
	my_action = /bt_action/idle_walk

/datum/behavior_tree/node/action/has_current_target
	my_action = /bt_action/has_current_target

/datum/behavior_tree/node/action/melee
	my_action = /bt_action/melee

/datum/behavior_tree/node/action/melee/circler
	my_action = /bt_action/melee/circler

/bt_action/has_current_target/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		return NODE_FAILURE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	return QDELETED(current_target) ? NODE_FAILURE : NODE_SUCCESS

/bt_action/melee
	var/sidestep_chance = 15
	var/sidestep_seeks_flank = FALSE

/bt_action/melee/circler
	sidestep_seeks_flank = TRUE

/bt_action/melee/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target) || !root.target_in_leash(current_target))
		abort(user, blackboard)
		return NODE_SUCCESS
	if(blackboard[AIBLK_SWING_AT])
		return NODE_RUNNING
	var/sneak_lost = root.movement_upkeep(current_target)
	if((get_dist(user, current_target) <= 1 && user.CanReach(current_target)) || sneak_lost)
		if(root.path || root.move_destination)
			user.clear_ai_path()
		if(user.doing || (blackboard[AIBLK_MELEE_READY_AT] || 0) > world.time)
			return NODE_RUNNING
		return begin_swing(user, root, current_target, blackboard)
	if(root.move_destination != current_target || !length(root.path))
		if(!user.set_ai_path_to(current_target))
			step_toward(user, root, current_target)
	return NODE_RUNNING

/bt_action/melee/proc/step_toward(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target)
	var/turf/next_step = get_step_towards(user, current_target)
	if(!next_step || next_step.is_blocked_turf(exclude_mobs = TRUE, source_atom = user) || !next_step.can_traverse_safely(user))
		return
	root.path = list(next_step)
	root.move_destination = current_target

/bt_action/melee/proc/begin_swing(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	if(!targetting_datum.can_attack(user, current_target) || current_target == user)
		abort(user, blackboard)
		return NODE_SUCCESS
	root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, targetting_datum.find_hidden_mobs(user, current_target))
	user.face_atom(current_target)
	var/forced_zone = blackboard[AIBLK_FORCED_ATTACK_ZONE]
	if(forced_zone)
		user.zone_selected = forced_zone
	if(!length(user.possible_a_intents))
		abort(user, blackboard)
		return NODE_SUCCESS
	user.a_intent = pick(user.possible_a_intents)
	var/reaction_time = user.npc_reaction_time()
	blackboard[AIBLK_SWING_TURF] = get_turf(current_target)
	blackboard[AIBLK_SWING_AT] = world.time + reaction_time
	INVOKE_ASYNC(src, PROC_REF(timed_resolve), user, current_target, reaction_time)
	return NODE_RUNNING

/bt_action/melee/proc/timed_resolve(mob/living/user, atom/current_target, reaction_time)
	sleep(reaction_time)
	if(QDELETED(user) || !user.ai_root)
		return
	var/list/blackboard = user.ai_root.blackboard
	if(!blackboard[AIBLK_SWING_AT])
		return
	if(QDELETED(current_target))
		blackboard -= AIBLK_SWING_AT
		blackboard -= AIBLK_SWING_TURF
		return
	resolve_swing(user, user.ai_root, current_target, blackboard)

/bt_action/melee/proc/resolve_swing(mob/living/user, datum/behavior_tree/node/parallel/root/root, atom/current_target, list/blackboard)
	var/atom/swing_at = user.pick_swing_target(current_target, blackboard[AIBLK_SWING_TURF], blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION])
	if(!swing_at)
		end_swing(blackboard)
		abort(user, blackboard)
		return FALSE
	if(world.time >= user.next_move && !user.claim_pack_swing(current_target))
		end_swing(blackboard)
		return TRUE
	swing(user, swing_at)
	if(QDELETED(user) || !user.ai_root)
		return FALSE
	if(prob(sidestep_chance))
		user.combat_sidestep(current_target, null, sidestep_seeks_flank)
	end_swing(blackboard)
	return TRUE

/bt_action/melee/proc/end_swing(list/blackboard)
	blackboard -= AIBLK_SWING_AT
	blackboard -= AIBLK_SWING_TURF
	blackboard[AIBLK_MELEE_READY_AT] = world.time + 0.2 SECONDS

/bt_action/melee/proc/swing(mob/living/user, atom/swing_at)
	user.ClickOn(swing_at, list())

/bt_action/melee/abort(mob/living/user, list/blackboard)
	SSai.release_claim(user)
	blackboard -= AIBLK_SWING_AT
	blackboard -= AIBLK_SWING_TURF
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	if(!root)
		return
	if(!blackboard[AIBLK_HIGHEST_THREAT_MOB])
		root.clear_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(root.path || root.move_destination)
		user.clear_ai_path()

/bt_action/fleeing/evaluate(mob/living/user, atom/target, list/blackboard)
	if(blackboard[AIBLK_TARGET_UNTHOUGHT])
		return NODE_FAILURE
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(blackboard[AIBLK_BASIC_MOB_FLEEING] && !QDELETED(current_target))
		return NODE_SUCCESS
	return NODE_FAILURE

/bt_action/run_away
	var/run_distance = 8

/bt_action/run_away/evaluate(mob/living/user, atom/target, list/blackboard)
	var/atom/flee_from = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION] || blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(flee_from))
		abort(user, blackboard)
		return NODE_SUCCESS
	if(!blackboard[AIBLK_FLEE_TO] && !plot_path_away_from(user, flee_from, blackboard))
		return NODE_SUCCESS
	if(!can_see(user, flee_from, run_distance))
		abort(user, blackboard)
		return NODE_SUCCESS
	if(isliving(flee_from))
		user.ai_root.note_sighting(flee_from)
	var/turf/flee_to = blackboard[AIBLK_FLEE_TO]
	user.ai_root.movement_upkeep(flee_to)
	if(!in_range(user, flee_to))
		if(!length(user.ai_root.path))
			user.set_ai_path_to(flee_to)
		return NODE_RUNNING
	if(plot_path_away_from(user, flee_from, blackboard))
		return NODE_RUNNING
	abort(user, blackboard)
	return NODE_SUCCESS

/bt_action/run_away/proc/plot_path_away_from(mob/living/user, atom/flee_from, list/blackboard)
	var/turf/target_destination = get_turf(user)
	var/static/list/offset_angles = list(45, 90, 135, 180, 225, 270)
	for(var/angle in offset_angles)
		var/turf/test_turf = get_furthest_turf(user, angle, flee_from)
		if(isnull(test_turf))
			continue
		var/distance_from_target = get_dist(flee_from, test_turf)
		if(distance_from_target <= get_dist(flee_from, target_destination))
			continue
		target_destination = test_turf
		if(distance_from_target == run_distance)
			break
	if(target_destination == get_turf(user))
		return FALSE
	blackboard[AIBLK_FLEE_TO] = target_destination
	user.set_ai_path_to(target_destination)
	return TRUE

/bt_action/run_away/proc/get_furthest_turf(mob/living/source, angle, atom/flee_from)
	var/turf/return_turf
	for(var/i in 1 to run_distance)
		var/turf/test_destination = get_ranged_target_turf_direct(source, flee_from, range = i, offset = angle)
		if(is_blocked_turf(test_destination, exclude_mobs = !source.density) || !source.npc_in_post(test_destination))
			break
		return_turf = test_destination
	return return_turf

/bt_action/run_away/abort(mob/living/user, list/blackboard)
	if(!blackboard[AIBLK_FLEE_TO])
		return
	blackboard -= AIBLK_FLEE_TO
	user.clear_ai_path()

/bt_action/run_away/recoil_from_pain/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/atom/flee_from = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(flee_from) || blackboard[AIBLK_BASIC_MOB_FLEEING] || world.time < (blackboard[AIBLK_BASIC_MOB_NEXT_FLEEING] || 0))
		return NODE_FAILURE
	if(root.order || user.pet_passive || user.pulledby || user.incapacitated() || !(user.mobility_flags & MOBILITY_MOVE))
		return NODE_FAILURE
	blackboard[AIBLK_BASIC_MOB_NEXT_FLEEING] = world.time + AI_PAIN_FLEE_COOLDOWN
	if(prob(user.chance_to_fight_through_pain()) || !plot_path_away_from(user, flee_from, blackboard))
		return NODE_FAILURE
	root.set_blackboard_key(AIBLK_BASIC_MOB_FLEEING, TRUE)
	blackboard -= AIBLK_TECH_THINK_AT
	addtimer(CALLBACK(user, TYPE_PROC_REF(/mob/living, recover_from_pain_flight), WEAKREF(flee_from), get_turf(flee_from)), AI_PAIN_FLEE_TIME)
	return NODE_FAILURE

/mob/living/proc/chance_to_fight_through_pain()
	var/might = (STASTR + STACON + STAWIL) / 3
	var/skill = max(get_wskill(get_active_held_item(), /datum/skill/combat/unarmed), get_wskill(get_inactive_held_item(), /datum/skill/combat/unarmed))
	return clamp(AI_PAIN_STAND_BASE + might * AI_PAIN_STAND_PER_STAT + skill * AI_PAIN_STAND_PER_SKILL, AI_PAIN_STAND_MIN, AI_PAIN_STAND_MAX)

/mob/living/proc/recover_from_pain_flight(datum/weakref/foe_ref, turf/left_at)
	if(!ai_root || ai_root.order || pet_passive)
		return
	ai_cancel_actions()
	ai_root.clear_blackboard_key(AIBLK_BASIC_MOB_FLEEING)
	var/list/blackboard = ai_root.blackboard
	var/mob/living/foe = foe_ref?.resolve()
	if(!isliving(foe) || foe.stat == DEAD || blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] || blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC])
		return
	blackboard[AIBLK_PURSUIT_SEEN_TARGET] = foe
	blackboard[AIBLK_PURSUIT_LAST_SEEN_AT] = world.time
	blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] = left_at

/bt_action/call_reinforcements
	var/reinforcements_range = 12

/bt_action/call_reinforcements/evaluate(mob/living/user, atom/target, list/blackboard)
	if(user.stat != CONSCIOUS || !ismob(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]))
		return NODE_SUCCESS
	if(blackboard[AIBLK_BASIC_MOB_REINFORCEMENTS_COOLDOWN] > world.time || blackboard[AIBLK_BASIC_MOB_TAMED])
		return NODE_SUCCESS
	var/call_say = blackboard[AIBLK_REINFORCEMENTS_SAY]
	if(!isnull(call_say))
		user.say(call_say, forced = "AI")
	else
		var/call_emote = blackboard[AIBLK_REINFORCEMENTS_EMOTE]
		user.ai_perform_emote(isnull(call_emote) ? "cries for help!" : call_emote)
	perform_reinforcements(user, blackboard)
	return NODE_SUCCESS

/bt_action/call_reinforcements/proc/perform_reinforcements(mob/living/user, list/blackboard)
	for(var/mob/other_mob in get_hearers_in_view(reinforcements_range, user))
		if(other_mob != user && user.faction_check_mob(target = other_mob, exact_match = FALSE) && other_mob.has_ai_brain() && !other_mob.ai_bb_get(AIBLK_BASIC_MOB_TAMED))
			other_mob.ai_answer_reinforcements(user, blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
	user.ai_root.set_blackboard_key(AIBLK_BASIC_MOB_REINFORCEMENTS_COOLDOWN, world.time + 30 SECONDS)

/bt_action/attack_obstructions
	var/can_attack_turfs = FALSE
	var/can_attack_dense_objects = FALSE

/bt_action/attack_obstructions/evaluate(mob/living/user, atom/target, list/blackboard)
	var/atom/current_target = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(QDELETED(current_target))
		return NODE_SUCCESS
	var/turf/next_step = get_step_towards(user, current_target)
	if(!next_step.is_blocked_turf(exclude_mobs = TRUE, source_atom = user))
		return NODE_SUCCESS
	if((blackboard[AIBLK_OBSTACLE_READY_AT] || 0) > world.time)
		return NODE_SUCCESS
	blackboard[AIBLK_OBSTACLE_READY_AT] = world.time + 2 SECONDS
	perform_obstruction_attack(user, current_target, blackboard)
	return NODE_SUCCESS

/bt_action/attack_obstructions/proc/perform_obstruction_attack(mob/living/user, atom/current_target, list/blackboard)
	if(ishuman(user))
		var/mob/living/carbon/human/human_pawn = user
		var/list/possible_intents = list()
		for(var/datum/intent/intent as anything in human_pawn.possible_a_intents)
			if(istype(intent, /datum/intent/unarmed/help) || istype(intent, /datum/intent/unarmed/shove) || istype(intent, /datum/intent/unarmed/grab))
				continue
			possible_intents |= intent
		if(length(possible_intents))
			human_pawn.a_intent = pick(possible_intents)
			human_pawn.used_intent = human_pawn.a_intent
	var/dir_to_next_step = get_dir(user, get_step_towards(user, current_target))
	if(ISDIAGONALDIR(dir_to_next_step))
		for(var/direction in GLOB.cardinals)
			if((direction & dir_to_next_step) && attack_in_direction(user, direction, blackboard))
				return
		return
	attack_in_direction(user, dir_to_next_step, blackboard)

/bt_action/attack_obstructions/proc/attack_in_direction(mob/living/user, direction, list/blackboard)
	var/turf/next_step = get_step(user, direction)
	if(!next_step.is_blocked_turf(exclude_mobs = TRUE, source_atom = user))
		return FALSE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	// Objs only, don't bash mobs
	for(var/obj/object in next_step.contents)
		if(!can_smash_object(user, object))
			continue
		root.set_blackboard_key(AIBLK_OBSTACLE_BASH_TARGET, blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
		root.set_blackboard_key(AIBLK_OBSTACLE_BASH_UNTIL, world.time + OBSTACLE_BASH_TARGET_MEMORY)
		if(ishuman(user) && !user.get_active_held_item())
			var/mob/living/carbon/human/unarmed_pawn = user
			INVOKE_ASYNC(unarmed_pawn, TYPE_PROC_REF(/mob/living/carbon/human, unarmed_bash_obstacle), object)
			return TRUE
		INVOKE_ASYNC(user, TYPE_PROC_REF(/mob, ClickOn), object, list())
		return TRUE
	if(can_attack_turfs)
		INVOKE_ASYNC(user, TYPE_PROC_REF(/mob, ClickOn), next_step)
		return TRUE
	return FALSE

/bt_action/attack_obstructions/proc/can_smash_object(mob/living/user, obj/object)
	if(!object.density && !can_attack_dense_objects)
		return FALSE
	if(object.IsObscured())
		return FALSE
	if(user.see_invisible < object.invisibility)
		return FALSE
	var/list/whitelist = user.ai_bb_get(AIBLK_OBSTACLE_TARGETING_WHITELIST)
	if(whitelist && !is_type_in_typecache(object, whitelist))
		return FALSE
	return TRUE

/datum/behavior_tree/node/parallel/root/proc/may_scavenge()
	return !scavenge_barred && !in_combat()

/datum/behavior_tree/node/parallel/root/proc/in_combat()
	if(is_live_foe(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]))
		enter_combat()
	else if(world.time >= enemy_check_at)
		enemy_check_at = world.time + SCAVENGE_CHECK_INTERVAL
		if(find_enemy_near())
			enter_combat()
	return world.time < combat_until

/datum/behavior_tree/node/parallel/root/proc/enter_combat()
	combat_until = world.time + AI_COMBAT_HOLD
	if(blackboard[AIBLK_EATING])
		pawn?.stop_all_doing()

/datum/behavior_tree/node/parallel/root/proc/is_live_foe(mob/living/foe)
	return isliving(foe) && !QDELETED(foe) && foe.stat != DEAD

/datum/behavior_tree/node/parallel/root/proc/find_enemy_near()
	var/mob/living/quarry = blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET]
	if(is_live_foe(quarry))
		return quarry
	quarry = blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] ? blackboard[AIBLK_PURSUIT_SEEN_TARGET] : null
	if(is_live_foe(quarry))
		return quarry
	if(possessed_tree?.passive || pawn.pet_passive)
		for(var/mob/living/grudge in blackboard[AIBLK_BASIC_MOB_RETALIATE_LIST])
			if(is_enemy_near(grudge))
				return grudge
		return
	for(var/mob/living/player in GLOB.player_list)
		if(is_enemy_near(player))
			return player
	for(var/mob/living/other as anything in GLOB.npc_list)
		if(is_enemy_near(other))
			return other

/datum/behavior_tree/node/parallel/root/proc/is_enemy_near(mob/living/other)
	if(other == pawn || QDELETED(other) || other.stat == DEAD || !isturf(other.loc))
		return FALSE
	if(max(abs(other.x - pawn.x), abs(other.y - pawn.y)) > SCAVENGE_GUARD_RANGE || abs(other.z - pawn.z) > 1)
		return FALSE
	if(other.hidden_from(pawn) || GODMODE_HIDDEN(other) || HAS_TRAIT(other, TRAIT_RUN_FOR_IT))
		return FALSE
	if(other.stat || other.z != pawn.z)
		return !pawn.faction_check_mob(other, FALSE)
	var/datum/targetting_datum/targetting = blackboard[AIBLK_TARGETTING_DATUM]
	return targetting?.can_attack(pawn, other)

/mob/living/proc/is_kin(mob/living/other)
	return faction_check_mob(other, FALSE) || istype(other, type) || istype(src, other.type)

/mob/living/proc/can_devour(mob/living/corpse)
	if(corpse.stat < DEAD || !isnull(corpse.ckey) || is_kin(corpse))
		return FALSE
	if(!iscarbon(corpse))
		return TRUE
	var/mob/living/carbon/carbon_corpse = corpse
	if(carbon_corpse.mind || carbon_corpse.last_mind)
		return FALSE
	var/obj/item/bodypart/chest = carbon_corpse.get_bodypart(BODY_ZONE_CHEST)
	return !chest?.skeletonized

/bt_action/find
	var/set_key
	var/ready_key
	var/search_ready_key
	var/search_field_key
	var/search_range = 9
	var/field_range = 7
	var/watches_corpses = FALSE
	var/watches_food = FALSE
	var/watches_weapons = FALSE

/bt_action/find/evaluate(mob/living/user, atom/target, list/blackboard)
	if(!wants_search(user, blackboard))
		return NODE_SUCCESS
	if(user.doing || (blackboard[search_ready_key] || 0) > world.time || held_back(user))
		user.ai_root.note_queued_behavior(FALSE)
		return NODE_SUCCESS
	user.ai_root.note_queued_behavior(TRUE)
	var/atom/found = search(user, blackboard)
	if(found)
		found_atom(user, found, blackboard)
		return NODE_SUCCESS
	if(!blackboard[search_field_key])
		blackboard[search_field_key] = new /datum/find_watch(user, max(field_range, ROUND_UP(max(getviewsize(world.view)) / 2)), src, user.ai_root)
	blackboard[search_ready_key] = world.time + (blackboard[search_field_key] ? 60 SECONDS : 2 SECONDS)
	return NODE_SUCCESS

/bt_action/find/proc/held_back(mob/living/user)
	return FALSE

/bt_action/find/proc/wants_search(mob/living/user, list/blackboard)
	var/datum/found = blackboard[set_key]
	return QDELETED(found)

/bt_action/find/proc/search(mob/living/user, list/blackboard)
	return null

/bt_action/find/proc/atom_allowed(atom/movable/checking, mob/living/user, list/blackboard)
	return FALSE

/bt_action/find/proc/found_atom(mob/living/user, atom/found, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	root.set_blackboard_key(set_key, found)
	if(ready_key)
		blackboard[ready_key] = next_think_pass(world.time + world.tick_lag)
	var/datum/field = blackboard[search_field_key]
	if(field)
		qdel(field)
	blackboard[search_ready_key] = world.time + 2 SECONDS
	root.cancel_actions()

/bt_action/find/proc/field_turf_found(turf/found_turf, datum/behavior_tree/node/parallel/root/root)
	var/mob/living/user = root.pawn
	for(var/atom/movable/maybe_item as anything in found_turf)
		if(maybe_item == user || !is_type_in_typecache(maybe_item, GLOB.find_and_set_interested_atoms))
			continue
		if(!atom_allowed(maybe_item, user, root.blackboard))
			continue
		root.blackboard[search_ready_key] = world.time
		qdel(root.blackboard[search_field_key])
		return

/bt_action/find/proc/field_atom_found(atom/movable/found, datum/behavior_tree/node/parallel/root/root)
	var/mob/living/user = root.pawn
	if(found == user || !atom_allowed(found, user, root.blackboard))
		return
	if(held_back(user))
		root.blackboard[search_ready_key] = world.time
		qdel(root.blackboard[search_field_key])
		return
	found_atom(user, found, root.blackboard)

/bt_action/find/abort(mob/living/user, list/blackboard)
	return

/bt_action/find/dead_bodies
	search_ready_key = AIBLK_CORPSE_SEARCH_READY_AT
	search_field_key = AIBLK_CORPSE_SEARCH_FIELD
	ready_key = AIBLK_CORPSE_READY_AT
	set_key = AIBLK_BASIC_MOB_CORPSE_TARGET
	field_range = 10
	watches_corpses = TRUE

/bt_action/find/dead_bodies/mole
	search_range = 7

/bt_action/find/dead_bodies/held_back(mob/living/user)
	return !user.ai_root.may_scavenge()

/bt_action/find/dead_bodies/wants_search(mob/living/user, list/blackboard)
	if(istype(user, /mob/living/simple_animal/hostile/retaliate/rogue))
		var/mob/living/simple_animal/hostile/retaliate/rogue/animal = user
		if(animal.food >= animal.food_max && !animal.eat_forever)
			return FALSE
	return ..()

/bt_action/find/dead_bodies/search(mob/living/user, list/blackboard)
	var/list/found = list()
	for(var/mob/living/corpse in oview(search_range, user))
		if(user.can_devour(corpse))
			found |= corpse
	if(length(found))
		return pick(found)

/bt_action/find/dead_bodies/atom_allowed(atom/movable/checking, mob/living/user, list/blackboard)
	if(checking == user || !isliving(checking))
		return FALSE
	return user.can_devour(checking)

/bt_action/find/food
	search_ready_key = AIBLK_FOOD_SEARCH_READY_AT
	search_field_key = AIBLK_FOOD_SEARCH_FIELD
	ready_key = AIBLK_FOOD_READY_AT
	set_key = AIBLK_BASIC_MOB_FOOD_TARGET
	field_range = 8
	watches_food = TRUE

/bt_action/find/food/held_back(mob/living/user)
	return !user.ai_root.may_scavenge()

/bt_action/find/food/search(mob/living/user, list/blackboard)
	var/list/foods = blackboard[AIBLK_BASIC_FOODS]
	if(!length(foods))
		return null
	var/list/found = typecache_filter_list(oview(search_range, user), foods)
	if(length(found))
		return pick(found)

/bt_action/find/food/atom_allowed(atom/movable/checking, mob/living/user, list/blackboard)
	var/list/foods = blackboard[AIBLK_BASIC_FOODS]
	return checking != user && length(foods) && is_type_in_typecache(checking, foods)

GLOBAL_REAL_VAR(find_corpse_watches) = 0
GLOBAL_REAL_VAR(find_weapon_watches) = 0
GLOBAL_REAL_VAR(list/find_food_types) = list()
GLOBAL_REAL_VAR(list/find_watches_by_z) = list()
GLOBAL_DATUM_INIT(find_turfs, /datum/find_turfs, new)

#define AI_FIND_CHUNK 8

// Listeners are shared per 8x8 chunk
/datum/find_turfs
	var/list/chunk_refs = list()

/datum/find_turfs/proc/chunk_index(chunk_x, chunk_y, chunk_z)
	var/per_row = CEILING(world.maxx / AI_FIND_CHUNK, 1)
	var/per_level = per_row * CEILING(world.maxy / AI_FIND_CHUNK, 1)
	return (chunk_z - 1) * per_level + chunk_y * per_row + chunk_x + 1

/datum/find_turfs/proc/retain(chunk_x, chunk_y, chunk_z)
	var/index = chunk_index(chunk_x, chunk_y, chunk_z)
	if(length(chunk_refs) < index)
		chunk_refs.len = index
	chunk_refs[index] += 1
	if(chunk_refs[index] == 1)
		for(var/turf/covered as anything in chunk_turfs(chunk_x, chunk_y, chunk_z))
			RegisterSignal(covered, COMSIG_ATOM_ENTERED, PROC_REF(on_entered))

/datum/find_turfs/proc/release(chunk_x, chunk_y, chunk_z)
	var/index = chunk_index(chunk_x, chunk_y, chunk_z)
	chunk_refs[index] -= 1
	if(chunk_refs[index] <= 0)
		chunk_refs[index] = null
		for(var/turf/covered as anything in chunk_turfs(chunk_x, chunk_y, chunk_z))
			UnregisterSignal(covered, COMSIG_ATOM_ENTERED)

/datum/find_turfs/proc/chunk_turfs(chunk_x, chunk_y, chunk_z)
	var/low_x = chunk_x * AI_FIND_CHUNK + 1
	var/low_y = chunk_y * AI_FIND_CHUNK + 1
	return block(locate(low_x, low_y, chunk_z), locate(min(world.maxx, low_x + AI_FIND_CHUNK - 1), min(world.maxy, low_y + AI_FIND_CHUNK - 1), chunk_z))

/datum/find_turfs/proc/retained_count()
	var/count = 0
	for(var/refs in chunk_refs)
		if(refs)
			count++
	return count

/datum/find_turfs/proc/on_entered(turf/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	find_entered(source, arrived)

/proc/find_entered(turf/location, atom/movable/arrived)
	if(!find_food_types[arrived.type] && !(find_weapon_watches && isitem(arrived)))
		if(!find_corpse_watches || !isliving(arrived))
			return
		var/mob/living/arrived_mob = arrived
		if(arrived_mob.stat < DEAD)
			return
	if(length(find_watches_by_z) < location.z)
		return
	var/list/watches = find_watches_by_z[location.z]
	if(!length(watches))
		return
	for(var/datum/find_watch/watch as anything in watches.Copy())
		if(!QDELETED(watch))
			watch.on_entered(location, arrived)

/datum/find_watch
	var/bt_action/find/finder
	var/datum/behavior_tree/node/parallel/root/target_root
	var/mob/living/host
	var/range
	var/center_x = 0
	var/center_y = 0
	var/center_z = 0
	var/chunk_low_x = 0
	var/chunk_low_y = 0
	var/chunk_high_x = -1
	var/chunk_high_y = -1
	var/chunk_z = 0
	var/inner_valid = FALSE
	var/counts_corpses = FALSE
	var/counts_weapons = FALSE
	var/list/counted_foods

/datum/find_watch/New(mob/living/new_host, new_range, bt_action/find/new_finder, datum/behavior_tree/node/parallel/root/new_root)
	. = ..()
	host = new_host
	range = new_range
	finder = new_finder
	target_root = new_root
	if(finder.watches_corpses)
		counts_corpses = TRUE
		find_corpse_watches++
	if(finder.watches_weapons)
		counts_weapons = TRUE
		find_weapon_watches++
	if(finder.watches_food)
		count_foods(target_root?.blackboard?[AIBLK_BASIC_FOODS])
		RegisterSignal(host, COMSIG_AI_BLACKBOARD_KEY_SET(AIBLK_BASIC_FOODS), PROC_REF(on_foods_set))
	RegisterSignal(host, COMSIG_MOVABLE_MOVED, PROC_REF(on_host_moved))
	RegisterSignal(host, COMSIG_PARENT_QDELETING, PROC_REF(on_host_deleted))
	if(isturf(host.loc))
		join_z(host.loc)
		move_coverage(host.loc)

/datum/find_watch/Destroy()
	if(center_z)
		leave_z()
	move_coverage(null)
	if(counts_corpses)
		find_corpse_watches--
	if(counts_weapons)
		find_weapon_watches--
	uncount_foods()
	if(target_root?.blackboard && finder)
		target_root.blackboard -= finder.search_field_key
	finder = null
	target_root = null
	host = null
	return ..()

/datum/find_watch/proc/on_host_deleted(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/datum/find_watch/proc/count_foods(list/foods)
	if(!length(foods))
		return
	counted_foods = foods.Copy()
	for(var/food_type in counted_foods)
		find_food_types[food_type] += 1

/datum/find_watch/proc/uncount_foods()
	for(var/food_type in counted_foods)
		find_food_types[food_type] -= 1
		if(find_food_types[food_type] <= 0)
			find_food_types -= food_type
	counted_foods = null

/datum/find_watch/proc/on_foods_set(datum/source, key)
	SIGNAL_HANDLER
	uncount_foods()
	count_foods(target_root?.blackboard?[AIBLK_BASIC_FOODS])

/datum/find_watch/proc/join_z(turf/center)
	center_x = center.x
	center_y = center.y
	center_z = center.z
	if(length(find_watches_by_z) < center_z)
		find_watches_by_z.len = center_z
	if(!find_watches_by_z[center_z])
		find_watches_by_z[center_z] = list()
	var/list/watches = find_watches_by_z[center_z]
	watches += src

/datum/find_watch/proc/leave_z()
	var/list/watches = find_watches_by_z[center_z]
	watches -= src
	center_z = 0

/datum/find_watch/proc/on_entered(turf/location, atom/movable/arrived)
	if(!center_z || location.z != center_z || abs(location.x - center_x) > range || abs(location.y - center_y) > range)
		return
	finder.field_atom_found(arrived, target_root)

// Full rescan on the first step
/datum/find_watch/proc/on_host_moved(atom/movable/source, atom/old_loc)
	SIGNAL_HANDLER
	var/turf/now = host.loc
	if(!isturf(now))
		if(center_z)
			leave_z()
		move_coverage(null)
		inner_valid = FALSE
		return
	move_coverage(now)
	var/old_x = center_x
	var/old_y = center_y
	var/partial = inner_valid && center_z == now.z
	if(center_z != now.z)
		if(center_z)
			leave_z()
		join_z(now)
	else
		center_x = now.x
		center_y = now.y
	inner_valid = TRUE
	var/inner = range - 1
	var/min_x = max(1, center_x - inner)
	var/max_x = min(world.maxx, center_x + inner)
	var/min_y = max(1, center_y - inner)
	var/max_y = min(world.maxy, center_y + inner)
	for(var/scan_x in min_x to max_x)
		if(partial && abs(scan_x - old_x) <= inner)
			if(!scan_column(scan_x, min_y, min(max_y, old_y - inner - 1)) || !scan_column(scan_x, max(min_y, old_y + inner + 1), max_y))
				return
		else if(!scan_column(scan_x, min_y, max_y))
			return

/datum/find_watch/proc/move_coverage(turf/center)
	var/new_low_x = 0
	var/new_low_y = 0
	var/new_high_x = -1
	var/new_high_y = -1
	var/new_z = 0
	if(center)
		new_low_x = round((max(1, center.x - range) - 1) / AI_FIND_CHUNK)
		new_low_y = round((max(1, center.y - range) - 1) / AI_FIND_CHUNK)
		new_high_x = round((min(world.maxx, center.x + range) - 1) / AI_FIND_CHUNK)
		new_high_y = round((min(world.maxy, center.y + range) - 1) / AI_FIND_CHUNK)
		new_z = center.z
	if(new_z == chunk_z && new_low_x == chunk_low_x && new_low_y == chunk_low_y && new_high_x == chunk_high_x && new_high_y == chunk_high_y)
		return
	var/datum/find_turfs/turfs = GLOB.find_turfs
	if(chunk_z)
		for(var/old_x in chunk_low_x to chunk_high_x)
			for(var/old_y in chunk_low_y to chunk_high_y)
				if(new_z != chunk_z || old_x < new_low_x || old_x > new_high_x || old_y < new_low_y || old_y > new_high_y)
					turfs.release(old_x, old_y, chunk_z)
	if(new_z)
		for(var/added_x in new_low_x to new_high_x)
			for(var/added_y in new_low_y to new_high_y)
				if(new_z != chunk_z || added_x < chunk_low_x || added_x > chunk_high_x || added_y < chunk_low_y || added_y > chunk_high_y)
					turfs.retain(added_x, added_y, new_z)
	chunk_low_x = new_low_x
	chunk_low_y = new_low_y
	chunk_high_x = new_high_x
	chunk_high_y = new_high_y
	chunk_z = new_z

/datum/find_watch/proc/scan_column(scan_x, from_y, to_y)
	for(var/scan_y in from_y to to_y)
		finder.field_turf_found(locate(scan_x, scan_y, center_z), target_root)
		if(QDELETED(src))
			return FALSE
	return TRUE

/bt_action/corpse_ready/evaluate(mob/living/user, atom/target, list/blackboard)
	var/atom/corpse = blackboard[AIBLK_BASIC_MOB_CORPSE_TARGET]
	if(QDELETED(corpse) || !ismob(corpse))
		user.ai_root.clear_blackboard_key(AIBLK_BASIC_MOB_CORPSE_TARGET)
		return NODE_FAILURE
	if((blackboard[AIBLK_CORPSE_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	return user.doing ? NODE_FAILURE : NODE_SUCCESS

/bt_action/food_ready/evaluate(mob/living/user, atom/target, list/blackboard)
	var/atom/food_target = blackboard[AIBLK_BASIC_MOB_FOOD_TARGET]
	if(QDELETED(food_target))
		user.ai_root.clear_blackboard_key(AIBLK_BASIC_MOB_FOOD_TARGET)
		return NODE_FAILURE
	if((blackboard[AIBLK_FOOD_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	return user.doing ? NODE_FAILURE : NODE_SUCCESS

/bt_action/eat
	interruptible = FALSE
	var/target_key
	var/eat_cooldown = 1.5 SECONDS

/bt_action/eat/evaluate(mob/living/user, atom/target, list/blackboard)
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	var/at_peace = root.may_scavenge()
	if(blackboard[AIBLK_EATING])
		if(!at_peace)
			user.stop_all_doing()
		return NODE_RUNNING
	if(!at_peace)
		var/mob/living/intruder = root.find_enemy_near()
		if(intruder)
			user.face_atom(intruder)
		abort(user, blackboard)
		root.nudge_scan_ready()
		return NODE_FAILURE
	if(!isnull(blackboard[AIBLK_EAT_RESULT]))
		var/succeeded = blackboard[AIBLK_EAT_RESULT]
		blackboard -= AIBLK_EAT_RESULT
		if(succeeded)
			return NODE_SUCCESS
		abort(user, blackboard)
		return NODE_FAILURE
	var/atom/movable/food = blackboard[target_key]
	if(QDELETED(food))
		abort(user, blackboard)
		return NODE_FAILURE
	root.movement_upkeep(food)
	if(get_dist(user, food) > 1 || !user.CanReach(food))
		if(root.move_destination != food || !length(root.path))
			user.set_ai_path_to(food)
		return NODE_RUNNING
	if(root.path || root.move_destination)
		user.clear_ai_path()
	if((blackboard[AIBLK_EAT_READY_AT] || 0) > world.time)
		return NODE_RUNNING
	return start_eating(user, food, blackboard)

/bt_action/eat/proc/start_eating(mob/living/user, atom/movable/food, list/blackboard)
	return NODE_FAILURE

/bt_action/eat/proc/finish_eating(mob/living/user, succeeded)
	if(QDELETED(user) || !user.ai_root)
		return
	var/list/blackboard = user.ai_root.blackboard
	blackboard -= AIBLK_EATING
	blackboard[AIBLK_EAT_RESULT] = succeeded
	blackboard[AIBLK_EAT_READY_AT] = world.time + eat_cooldown

/bt_action/eat/abort(mob/living/user, list/blackboard)
	user.ai_root?.clear_blackboard_key(target_key)
	blackboard -= AIBLK_EAT_RESULT
	if(user.ai_root?.path || user.ai_root?.move_destination)
		user.clear_ai_path()

/bt_action/eat/dead_body
	target_key = AIBLK_BASIC_MOB_CORPSE_TARGET

/bt_action/eat/dead_body/start_eating(mob/living/user, atom/movable/food, list/blackboard)
	var/mob/living/corpse = food
	if(user.incapacitated() || !user.can_devour(corpse))
		blackboard[AIBLK_EAT_READY_AT] = world.time + eat_cooldown
		abort(user, blackboard)
		return NODE_FAILURE
	var/datum/targetting_datum/targetting_datum = blackboard[AIBLK_TARGETTING_DATUM]
	user.ai_root.set_blackboard_key(AIBLK_BASIC_MOB_CURRENT_TARGET_HIDING_LOCATION, targetting_datum?.find_hidden_mobs(user, corpse))
	user.face_atom(corpse)
	user.visible_message(span_danger("[user] starts to rip apart [corpse]!"))
	blackboard[AIBLK_EATING] = TRUE
	INVOKE_ASYNC(src, PROC_REF(devour), user, corpse)
	return NODE_RUNNING

/bt_action/eat/dead_body/proc/devour(mob/living/simple_animal/user, mob/living/corpse)
	if(do_after(user, 10 SECONDS, target = corpse) && !QDELETED(corpse))
		if(iscarbon(corpse))
			dismember(corpse)
		else
			if(user.attack_sound)
				playsound(user, pick(user.attack_sound), 100, TRUE, -1)
			corpse.gib()
	finish_eating(user, TRUE)

/bt_action/eat/dead_body/proc/dismember(mob/living/carbon/corpse)
	for(var/zone in list(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG))
		var/obj/item/bodypart/limb = corpse.get_bodypart(zone)
		if(limb && prob(2))
			limb.dismember()
			return
	var/obj/item/bodypart/head = corpse.get_bodypart(BODY_ZONE_HEAD)
	if(head)
		head.dismember()
		return
	var/obj/item/bodypart/chest = corpse.get_bodypart(BODY_ZONE_CHEST)
	if(chest && !chest.dismember())
		corpse.gib()

/bt_action/eat/from_ground
	target_key = AIBLK_BASIC_MOB_FOOD_TARGET
	eat_cooldown = 5 SECONDS

/bt_action/eat/from_ground/start_eating(mob/living/user, atom/movable/food, list/blackboard)
	user.face_atom(food)
	if(istype(user, /mob/living/simple_animal/hostile/retaliate/rogue))
		var/mob/living/simple_animal/hostile/retaliate/rogue/animal = user
		if(animal.food >= animal.food_max && !animal.eat_forever)
			blackboard[AIBLK_EAT_READY_AT] = world.time + eat_cooldown
			abort(user, blackboard)
			return NODE_FAILURE
	else if(issimple(user))
		blackboard[AIBLK_EAT_READY_AT] = world.time + eat_cooldown
		abort(user, blackboard)
		return NODE_FAILURE
	user.visible_message(span_danger("[user] munches on [food]!"))
	blackboard[AIBLK_EATING] = TRUE
	INVOKE_ASYNC(src, PROC_REF(munch), user, food)
	return NODE_RUNNING

/bt_action/eat/from_ground/proc/munch(mob/living/simple_animal/hostile/retaliate/rogue/user, atom/movable/food)
	var/succeeded = do_after(user, 5 SECONDS, target = food) && !QDELETED(food)
	if(succeeded)
		playsound(user, 'sound/misc/eat.ogg', rand(30, 60), TRUE)
		qdel(food)
		user.food = max(user.food + 30, 100)
	finish_eating(user, succeeded)

/bt_action/appended
	var/tail
	var/location_key

/bt_action/appended/evaluate(mob/living/user, atom/target, list/blackboard)
	if(!(blackboard[AIBLK_APPENDED] & tail))
		return NODE_FAILURE
	if(!location_key)
		return NODE_SUCCESS
	var/atom/location = blackboard[location_key]
	if(QDELETED(location))
		return NODE_FAILURE
	return NODE_SUCCESS

/bt_action/travel
	var/location_key = AIBLK_TRAVEL_DESTINATION
	var/clear_target = FALSE

/bt_action/travel/evaluate(mob/living/user, atom/target, list/blackboard)
	var/atom/destination = blackboard[location_key]
	if(QDELETED(destination))
		abort(user, blackboard)
		return NODE_FAILURE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	root.movement_upkeep(destination)
	if(get_dist(user, destination) > 0)
		if(root.move_destination != destination || !length(root.path))
			if(!user.set_ai_path_to(destination) && get_dist(user, destination) > 0 && !length(root.path))
				return NODE_RUNNING
		return NODE_RUNNING
	arrived(user, blackboard)
	return NODE_SUCCESS

/bt_action/travel/proc/arrived(mob/living/user, list/blackboard)
	abort(user, blackboard)

/bt_action/travel/abort(mob/living/user, list/blackboard)
	if(clear_target)
		user.ai_root?.clear_blackboard_key(location_key)
	if(user.ai_root?.path || user.ai_root?.move_destination)
		user.clear_ai_path()

/bt_action/travel/and_clear_target
	clear_target = TRUE

/bt_action/travel/and_clear_target/reinforce
	location_key = AIBLK_BASIC_MOB_REINFORCEMENT_TARGET

/bt_action/travel/and_clear_target/wander
	location_key = AIBLK_WANDER_POINT

/bt_action/travel/and_clear_target/deadite
	location_key = AIBLK_DEADITE_TRAVEL_TARGET

/bt_action/deadite_travelling/evaluate(mob/living/user, atom/target, list/blackboard)
	var/turf/migration_target_turf = blackboard[AIBLK_DEADITE_MIGRATION_TARGET]
	if(!migration_target_turf || QDELETED(migration_target_turf) || !blackboard[AIBLK_DEADITE_TRAVEL_TARGET])
		return NODE_FAILURE
	return get_dist(get_turf(user), migration_target_turf) != 0 ? NODE_SUCCESS : NODE_FAILURE

/bt_action/deadite_done/evaluate(mob/living/user, atom/target, list/blackboard)
	var/list/migration_path = blackboard[AIBLK_DEADITE_MIGRATION_PATH]
	var/turf/migration_target_turf = blackboard[AIBLK_DEADITE_MIGRATION_TARGET]
	if(!LAZYLEN(migration_path) || !migration_target_turf)
		return NODE_FAILURE
	var/current_index = 0
	for(var/i in 1 to LAZYLEN(migration_path))
		var/datum/weakref/ref = migration_path[i]
		if(ref.resolve() == migration_target_turf)
			current_index = i
			break
	if(current_index != LAZYLEN(migration_path))
		return NODE_FAILURE
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	root.clear_blackboard_key(AIBLK_DEADITE_MIGRATION_PATH)
	root.clear_blackboard_key(AIBLK_DEADITE_MIGRATION_TARGET)
	blackboard[AIBLK_APPENDED] &= ~BT_TAIL_DEADITE
	return NODE_SUCCESS

/bt_action/deadite_next_step/evaluate(mob/living/user, atom/target, list/blackboard)
	var/list/path = blackboard[AIBLK_DEADITE_MIGRATION_PATH]
	if(!LAZYLEN(path))
		return NODE_FAILURE
	if((blackboard[AIBLK_MIGRATION_STEP_READY_AT] || 0) > world.time)
		return NODE_SUCCESS
	blackboard[AIBLK_MIGRATION_STEP_READY_AT] = world.time + 3 SECONDS
	perform_next_step(user, path, blackboard)
	return NODE_SUCCESS

/bt_action/deadite_next_step/proc/perform_next_step(mob/living/user, list/path, list/blackboard)
	if(blackboard[AIBLK_DEADITE_TRAVEL_TARGET])
		return
	var/atom/current_blackboard_target = blackboard[AIBLK_DEADITE_MIGRATION_TARGET]
	var/current_index = 0
	for(var/i in 1 to LAZYLEN(path))
		var/datum/weakref/ref = path[i]
		if(ref.resolve() == current_blackboard_target)
			current_index = i
			break
	var/target_path_index = min(current_index + 1, LAZYLEN(path))
	var/datum/weakref/next_ref = path[target_path_index]
	var/turf/next_turf = next_ref.resolve()
	if(QDELETED(next_turf))
		return
	var/datum/behavior_tree/node/parallel/root/root = user.ai_root
	root.set_blackboard_key(AIBLK_DEADITE_MIGRATION_TARGET, next_turf)
	root.set_blackboard_key(AIBLK_DEADITE_TRAVEL_TARGET, next_turf)

/bt_action/succeed/evaluate(mob/living/user, atom/target, list/blackboard)
	return NODE_SUCCESS

/datum/behavior_tree/node/action/fleeing
	my_action = /bt_action/fleeing
/datum/behavior_tree/node/action/run_away
	my_action = /bt_action/run_away
/datum/behavior_tree/node/action/recoil_from_pain
	my_action = /bt_action/run_away/recoil_from_pain
/datum/behavior_tree/node/action/call_reinforcements
	my_action = /bt_action/call_reinforcements
/datum/behavior_tree/node/action/attack_obstructions
	my_action = /bt_action/attack_obstructions
/datum/behavior_tree/node/action/find/dead_bodies
	my_action = /bt_action/find/dead_bodies
/datum/behavior_tree/node/action/find/dead_bodies/mole
	my_action = /bt_action/find/dead_bodies/mole
/datum/behavior_tree/node/action/find/food
	my_action = /bt_action/find/food
/datum/behavior_tree/node/action/corpse_ready
	my_action = /bt_action/corpse_ready
/datum/behavior_tree/node/action/food_ready
	my_action = /bt_action/food_ready
/datum/behavior_tree/node/action/eat/dead_body
	my_action = /bt_action/eat/dead_body
/datum/behavior_tree/node/action/eat/from_ground
	my_action = /bt_action/eat/from_ground
/datum/behavior_tree/node/action/succeed
	my_action = /bt_action/succeed

/datum/behavior_tree/node/action/appended/travel
	my_action = /bt_action/appended/travel
/datum/behavior_tree/node/action/appended/travel/and_clear_target
	my_action = /bt_action/appended/travel/and_clear_target
/datum/behavior_tree/node/action/appended/travel/reinforce
	my_action = /bt_action/appended/travel/reinforce
/datum/behavior_tree/node/action/appended/travel/wander
	my_action = /bt_action/appended/travel/wander
/datum/behavior_tree/node/action/appended/deadite_migration
	my_action = /bt_action/appended/deadite_migration

/datum/behavior_tree/node/action/travel
	my_action = /bt_action/travel
/datum/behavior_tree/node/action/travel/and_clear_target
	my_action = /bt_action/travel/and_clear_target
/datum/behavior_tree/node/action/travel/and_clear_target/reinforce
	my_action = /bt_action/travel/and_clear_target/reinforce
/datum/behavior_tree/node/action/travel/and_clear_target/wander
	my_action = /bt_action/travel/and_clear_target/wander
/datum/behavior_tree/node/action/travel/and_clear_target/deadite
	my_action = /bt_action/travel/and_clear_target/deadite
/datum/behavior_tree/node/action/deadite_travelling
	my_action = /bt_action/deadite_travelling
/datum/behavior_tree/node/action/deadite_done
	my_action = /bt_action/deadite_done
/datum/behavior_tree/node/action/deadite_next_step
	my_action = /bt_action/deadite_next_step

/bt_action/appended/travel
	tail = BT_TAIL_TRAVEL
	location_key = AIBLK_TRAVEL_DESTINATION
/bt_action/appended/travel/and_clear_target
	tail = BT_TAIL_TRAVEL_CLEAR
/bt_action/appended/travel/reinforce
	tail = BT_TAIL_REINFORCE
	location_key = AIBLK_BASIC_MOB_REINFORCEMENT_TARGET
/bt_action/appended/travel/wander
	tail = BT_TAIL_WANDER
	location_key = AIBLK_WANDER_POINT
/bt_action/appended/deadite_migration
	tail = BT_TAIL_DEADITE

/datum/behavior_tree/node/sequence/flee
	my_nodes = list(
		/datum/behavior_tree/node/action/fleeing,
		/datum/behavior_tree/node/action/run_away,
	)

/datum/behavior_tree/node/sequence/corpse_scavenge
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/corpse_scavenge/mole
	my_nodes = list(
		/datum/behavior_tree/node/action/find/dead_bodies/mole,
		/datum/behavior_tree/node/action/corpse_ready,
		/datum/behavior_tree/node/action/eat/dead_body,
	)

/datum/behavior_tree/node/sequence/forage
	my_nodes = list(
		/datum/behavior_tree/node/action/find/food,
		/datum/behavior_tree/node/action/food_ready,
		/datum/behavior_tree/node/action/eat/from_ground,
	)

/datum/behavior_tree/node/sequence/appended_travel
	my_nodes = list(
		/datum/behavior_tree/node/action/appended/travel,
		/datum/behavior_tree/node/action/travel,
	)

/datum/behavior_tree/node/sequence/appended_travel/and_clear_target
	my_nodes = list(
		/datum/behavior_tree/node/action/appended/travel/and_clear_target,
		/datum/behavior_tree/node/action/travel/and_clear_target,
	)

/datum/behavior_tree/node/sequence/appended_travel/reinforce
	my_nodes = list(
		/datum/behavior_tree/node/action/appended/travel/reinforce,
		/datum/behavior_tree/node/action/travel/and_clear_target/reinforce,
	)

/datum/behavior_tree/node/sequence/appended_travel/wander
	my_nodes = list(
		/datum/behavior_tree/node/action/appended/travel/wander,
		/datum/behavior_tree/node/action/travel/and_clear_target/wander,
	)

/datum/behavior_tree/node/sequence/appended_deadite_migration
	my_nodes = list(
		/datum/behavior_tree/node/action/appended/deadite_migration,
		/datum/behavior_tree/node/selector/deadite_migration,
	)

/datum/behavior_tree/node/selector/deadite_migration
	my_nodes = list(
		/datum/behavior_tree/node/sequence/deadite_travel,
		/datum/behavior_tree/node/action/deadite_done,
		/datum/behavior_tree/node/action/deadite_next_step,
		/datum/behavior_tree/node/action/succeed,
	)

/datum/behavior_tree/node/sequence/deadite_travel
	my_nodes = list(
		/datum/behavior_tree/node/action/deadite_travelling,
		/datum/behavior_tree/node/action/travel/and_clear_target/deadite,
	)

#undef AI_FIND_CHUNK
