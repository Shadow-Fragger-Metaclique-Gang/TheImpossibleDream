/// Moves the pawn's brain toward `goal`, kept until replaced or held.
/mob/living/proc/ai_move_toward(atom/goal)
	if(ai_root)
		ai_root.blackboard[AIBLK_MOVE_GOAL] = goal

/// Stops the pawn's brain moving toward its movement target.
/mob/living/proc/ai_hold_position()
	if(!ai_root)
		return
	ai_root.blackboard -= AIBLK_MOVE_GOAL
	if(ai_root.path || ai_root.move_destination || ai_root.path_request_id)
		clear_ai_path()

/// Whether the pawn still carries a bow and a quiver, cached for a while so the worn-item scan is rare.
/mob/living/carbon/human/proc/npc_archer_equipment_valid()
	if(world.time < ai_bb_get(AIBLK_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY))
		var/obj/item/gun/ballistic/revolver/grenadelauncher/cached_bow = ai_bb_get(AIBLK_ARCHER_NPC_BOW)
		var/obj/item/quiver/cached_quiver = ai_bb_get(AIBLK_ARCHER_NPC_QUIVER)
		if(QDELETED(cached_bow) || QDELETED(cached_quiver) || cached_bow.loc != src || cached_quiver.loc != src)
			npc_archer_clear_equipment()
			return FALSE
		return TRUE

	npc_archer_clear_equipment()

	// Locate the bow and quiver directly from hands/worn slots. The AI inventory manager only
	// classifies gear it saw equipped after it was created, so items spawned onto the mob (bow,
	// quiver) are often never registered - trust the mob's own inventory instead.
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = _find_archer_bow(src)
	if(!bow)
		AI_THINK(src, "BOW-VALIDATE: no bow in hands or worn")
		return FALSE

	var/obj/item/quiver/quiver = _find_archer_quiver(src)
	if(!quiver)
		AI_THINK(src, "BOW-VALIDATE: no quiver worn")
		return FALSE

	ai_bb_set(AIBLK_ARCHER_NPC_BOW, bow)
	ai_bb_set(AIBLK_ARCHER_NPC_QUIVER, quiver)
	ai_bb_set(AIBLK_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY, world.time + ARCHER_NPC_EQUIPMENT_CACHE_TIME)
	return TRUE

/mob/living/carbon/human/proc/npc_archer_clear_equipment()
	ai_bb_clear(AIBLK_ARCHER_NPC_BOW)
	ai_bb_clear(AIBLK_ARCHER_NPC_QUIVER)
	ai_bb_clear(AIBLK_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY)

/// The arrow the archer should go and pick up this think pass, or null; picks a new one when none is set.
/mob/living/carbon/human/proc/npc_arrow_wanted()
	if(!npc_archer_equipment_valid())
		return null
	var/obj/item/quiver/Q = ai_bb_get(AIBLK_ARCHER_NPC_QUIVER)

	if(Q.get_current_weight() >= (Q.max_storage - ARCHER_NPC_SCAVENGE_RESERVE))
		return null
	var/mob/living/threat = ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(isliving(threat) && threat.stat != DEAD)
		var/threat_dist = get_dist(src, threat)
		if(threat_dist <= ARCHER_NPC_SCAVENGE_SAFE_DIST)
			return null
		if(threat_dist <= ARCHER_NPC_SHOOT_RANGE && length(Q.arrows) >= ARCHER_NPC_SCAVENGE_COMBAT_FLOOR)
			return null
	if(!ai_bb_get(AIBLK_ARCHER_NPC_TARGET_ARROW))
		var/obj/item/arrow = _find_nearby_arrow(get_turf(src), Q)
		if(!arrow)
			return null
		ai_bb_set(AIBLK_ARCHER_NPC_TARGET_ARROW, arrow)

	AI_THINK(src, "SCAVENGE: quiver [Q.get_current_weight()]/[Q.max_storage] (cap [Q.max_storage - ARCHER_NPC_SCAVENGE_RESERVE]), [length(Q.arrows)] loose - going for [ai_bb_get(AIBLK_ARCHER_NPC_TARGET_ARROW)]")
	return ai_bb_get(AIBLK_ARCHER_NPC_TARGET_ARROW)

/proc/_find_nearby_arrow(turf/pawn_turf, obj/item/quiver/Q)
	for(var/obj/item/ammo_casing/arrow in range(ARCHER_NPC_ARROW_SEARCH_RANGE, pawn_turf))
		if(!isturf(arrow.loc))
			continue
		if(istype(arrow, Q.allowed_ammo_type))
			return arrow
	return null

/// Stows an arrow within reach in a worn quiver that takes it.
/mob/living/carbon/human/proc/npc_retrieve_arrow(obj/item/ammo_casing/arrow)
	if(!arrow || QDELETED(arrow) || !isturf(arrow.loc))
		return FALSE

	if(!CanReach(arrow))
		AI_THINK(src, "SCAVENGE: can't reach [arrow], dropping it")
		return FALSE

	// Find the quiver again at perform time in case equipment changed
	var/obj/item/quiver/Q = null
	for(var/obj/item/quiver/worn in get_equipped_items())
		if(istype(arrow, worn.allowed_ammo_type))
			Q = worn
			break

	if(!Q || Q.get_current_weight() >= (Q.max_storage - ARCHER_NPC_SCAVENGE_RESERVE))
		AI_THINK(src, "SCAVENGE: quiver full or missing, aborting")
		return FALSE

	if(!Q.eatarrow(arrow))
		AI_THINK(src, "SCAVENGE: [arrow] wouldn't fit, aborting")
		return FALSE

	AI_THINK(src, "SCAVENGE: stowed [arrow] - now [Q.get_current_weight()]/[Q.max_storage], [length(Q.arrows)] loose")
	return TRUE

/// Whether the archer wants to shoot this think pass; when it does not, any stashed melee weapon goes back in hand.
/mob/living/carbon/human/proc/npc_bow_wanted()
	if(!npc_archer_equipment_valid())
		return FALSE
	var/atom/target = ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(!isliving(target))
		_restore_stashed_weapon(src)
		return FALSE

	var/obj/item/quiver/Q = ai_bb_get(AIBLK_ARCHER_NPC_QUIVER)
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = ai_bb_get(AIBLK_ARCHER_NPC_BOW)
	if(!length(Q?.arrows) && !bow?.chambered)
		AI_THINK(src, "BOW: out of arrows - falling back to melee")
		_restore_stashed_weapon(src)
		return FALSE

	var/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/crossbow = bow
	if(istype(crossbow) && !crossbow.chambered && !crossbow.cocked && get_dist(src, target) <= ARCHER_NPC_KITE_FLOOR)
		_restore_stashed_weapon(src)
		return FALSE
	if(get_dist(src, target) <= ARCHER_NPC_KITE_FLOOR && !_archer_retreat_turf(src, target))
		AI_THINK(src, "BOW: boxed in at dist [get_dist(src, target)], no retreat turf - drawing steel")
		_restore_stashed_weapon(src)
		return FALSE
	return TRUE

/// Enters the bow stance against `target`: bow in the active hand, arrow nocked, first retreat burst committed; FALSE when it cannot.
/mob/living/carbon/human/proc/npc_bow_setup(mob/living/target)
	if(!isliving(target))
		return FALSE
	if(incapacitated())
		return FALSE

	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = _find_archer_bow(src)
	if(!bow)
		AI_THINK(src, "BOW-STANCE: _find_archer_bow found nothing (bow not in hands/worn)")
		return FALSE

	if(get_active_held_item() != bow)
		_enter_bow_stance(src, bow)
		var/obj/item/blocker = get_active_held_item()
		if(blocker != bow)
			AI_THINK(src, "BOW-STANCE: could not draw bow, active hand blocked by [blocker || "nothing"][blocker && HAS_TRAIT(blocker, TRAIT_NODROP) ? " (NODROP)" : ""]")
			return FALSE

	var/turf/retreat
	if(get_dist(src, target) <= ARCHER_NPC_KITE_RANGE)
		retreat = _archer_retreat_turf(src, target)
		if(retreat)
			_archer_commit_burst(src, retreat)
	ai_move_toward(retreat || get_turf(src))
	SEND_SIGNAL(src, COMSIG_COMBAT_TARGET_SET, TRUE)
	if(istype(bow, /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow))
		ai_bb_set(AIBLK_ARCHER_NPC_NEXT_SHOT, world.time)
	else
		if(!_chamber_from_quiver(src, bow))
			return FALSE
		if(ai_bb_get(AIBLK_ARCHER_NPC_NEXT_SHOT) < world.time) // a future stamp is a draw already in progress - replanning must not restart it
			ai_bb_set(AIBLK_ARCHER_NPC_NEXT_SHOT, world.time + bow.get_npc_chargetime(src))
	return TRUE

/// Whether this bow step would cock a crossbow, which sleeps for the cocking do_after.
/mob/living/carbon/human/proc/npc_bow_step_sleeps()
	var/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/bow = get_active_held_item()
	return istype(bow) && !bow.chambered && !bow.cocked

/// One bow step: re-draw if needed, nock, aim and loose when ready, then kite, juke or hold; FALSE when the bow fight should end.
/mob/living/carbon/human/proc/npc_bow_step(mob/living/target)
	if(incapacitated())
		return FALSE

	if(!isliving(target) || target.stat == DEAD)
		return FALSE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = get_active_held_item()
	if(!istype(bow))
		bow = _find_archer_bow(src)
		if(!bow)
			return FALSE
		_enter_bow_stance(src, bow)
		if(get_active_held_item() != bow)
			return FALSE

	var/dist = get_dist(src, target)
	var/is_crossbow = istype(bow, /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow)

	if(!bow.chambered)
		if(is_crossbow)
			if(!_quiver_has_ammo(src))
				return FALSE
			var/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/crossbow = bow
			if(!crossbow.cocked && dist <= ARCHER_NPC_KITE_FLOOR)
				return FALSE
			if(!crossbow.cocked && dist <= ARCHER_NPC_KITE_RANGE)
				var/turf/room = _archer_retreat_turf(src, target)
				if(room)
					_archer_commit_burst(src, room)
					ai_move_toward(room)
					return TRUE
			if(!_reload_crossbow(src, bow, target))
				return TRUE
		else if(!_chamber_from_quiver(src, bow))
			return FALSE

	face_atom(target)

	var/has_lane = _archer_has_firing_lane(get_turf(src), target)
	var/has_los = can_see(src, target, ARCHER_NPC_SHOOT_RANGE)

	if(has_lane && bow.chambered && world.time >= ai_bb_get(AIBLK_ARCHER_NPC_NEXT_SHOT) && has_los)
		var/release_at = ai_bb_get(AIBLK_ARCHER_NPC_AIM_RELEASE)
		if(!release_at)
			ai_bb_set(AIBLK_ARCHER_NPC_AIM_LOCK_TURF, get_turf(target))
			ai_bb_set(AIBLK_ARCHER_NPC_AIM_RELEASE, world.time + get_ranged_aim_window())
		else if(world.time >= release_at)
			_loose_arrow(src, target, bow, ai_bb_get(AIBLK_ARCHER_NPC_AIM_LOCK_TURF))
			ai_bb_clear(AIBLK_ARCHER_NPC_AIM_LOCK_TURF)
			ai_bb_clear(AIBLK_ARCHER_NPC_AIM_RELEASE)
			if(is_crossbow)
				ai_bb_set(AIBLK_ARCHER_NPC_NEXT_SHOT, world.time)
			else
				ai_bb_set(AIBLK_ARCHER_NPC_NEXT_SHOT, world.time + bow.get_npc_chargetime(src))
			if(dist > ARCHER_NPC_JUKE_MIN_DIST)
				var/turf/juke = _archer_reposition_turf(src, target)
				if(juke)
					_archer_commit_burst(src, juke)

	var/draw_slow = _bow_draw_slowdown(bow)
	if(draw_slow && !is_crossbow)
		add_movespeed_modifier(MOVESPEED_ID_CHARGING, update = TRUE, priority = 100, override = TRUE, multiplicative_slowdown = draw_slow, movetypes = GROUND)
	else
		remove_movespeed_modifier(MOVESPEED_ID_CHARGING)

	if(!has_lane)
		ai_bb_clear(AIBLK_ARCHER_NPC_AIM_LOCK_TURF)
		ai_bb_clear(AIBLK_ARCHER_NPC_AIM_RELEASE)
		var/turf/lane = _archer_firing_lane_turf(src, target)
		if(lane)
			ai_move_toward(lane)
			return TRUE

	if(dist > ARCHER_NPC_SHOOT_RANGE)
		ai_move_toward(target)
		return TRUE
	var/turf/juke_to = ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_TURF)
	if(juke_to && world.time < ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_UNTIL) && get_turf(src) != juke_to && !juke_to.is_blocked_turf(exclude_mobs = TRUE))
		ai_move_toward(juke_to)
		return TRUE
	if(juke_to)
		_archer_end_burst(src, dist > ARCHER_NPC_KITE_FLOOR)

	if(!has_los && dist > ARCHER_NPC_KITE_RANGE)
		var/turf/vantage = _archer_los_turf(src, target)
		ai_move_toward(vantage || target) // sight blocked - sidestep for an angle, or push in until one opens
		return TRUE

	var/plant_until = ai_bb_get(AIBLK_ARCHER_NPC_HOLD_UNTIL)
	if(plant_until && dist > ARCHER_NPC_KITE_FLOOR)
		if(world.time < plant_until)
			ai_hold_position()
			return TRUE
		ai_bb_clear(AIBLK_ARCHER_NPC_HOLD_UNTIL)

	if(dist > ARCHER_NPC_KITE_RANGE)
		ai_hold_position() // in the pocket (kite < dist <= shoot) - hold and loose
		return TRUE
	var/turf/retreat = _archer_retreat_turf(src, target)
	if(retreat)
		_archer_commit_burst(src, retreat)
		ai_move_toward(retreat)
	else if(dist <= ARCHER_NPC_KITE_FLOOR)
		return FALSE // boxed in with the foe adjacent - draw steel
	else
		ai_hold_position() // boxed in but they're not adjacent - stand and shoot
	return TRUE

/// Leaves the bow stance: forgets the aim, hold and burst, and puts the stashed melee weapon back in hand.
/mob/living/carbon/human/proc/npc_bow_end()
	ai_bb_clear(AIBLK_ARCHER_NPC_AIM_LOCK_TURF)
	ai_bb_clear(AIBLK_ARCHER_NPC_AIM_RELEASE)
	ai_bb_clear(AIBLK_ARCHER_NPC_HOLD_UNTIL)
	_archer_end_burst(src, FALSE)
	_restore_stashed_weapon(src)

/proc/_archer_commit_burst(mob/living/carbon/human/pawn, turf/destination)
	var/tiles = get_dist(get_turf(pawn), destination)
	pawn.ai_bb_set(AIBLK_ARCHER_NPC_REPOSITION_TURF, destination)
	pawn.ai_bb_set(AIBLK_ARCHER_NPC_REPOSITION_UNTIL, world.time + max(ARCHER_NPC_REPOSITION_TIME, tiles * ARCHER_NPC_BURST_PER_TILE))

/proc/_archer_end_burst(mob/living/carbon/human/pawn, plant)
	pawn.ai_bb_clear(AIBLK_ARCHER_NPC_REPOSITION_TURF)
	pawn.ai_bb_clear(AIBLK_ARCHER_NPC_REPOSITION_UNTIL)
	if(plant)
		pawn.ai_bb_set(AIBLK_ARCHER_NPC_HOLD_UNTIL, world.time + ARCHER_NPC_PLANT_TIME)

/proc/_archer_retreat_turf(mob/living/carbon/human/pawn, atom/target)
	var/away = get_dir(target, pawn)
	var/turf/best = null
	var/turf/probe = get_turf(pawn)
	for(var/i in 1 to ARCHER_NPC_RETREAT_PROJECT)
		var/turf/next = get_step(probe, away)
		if(!next || next.is_blocked_turf(exclude_mobs = TRUE))
			break
		if(get_dist(next, target) > ARCHER_NPC_SHOOT_RANGE)
			break
		best = next
		probe = next
	if(best)
		return best
	var/cur_dist = get_dist(pawn, target)
	var/list/dirs = GLOB.alldirs.Copy()
	dirs -= get_dir(pawn, target)
	shuffle_inplace(dirs)
	for(var/dir in dirs)
		var/turf/step = get_step(pawn, dir)
		if(!step || step.is_blocked_turf(exclude_mobs = TRUE))
			continue
		if(get_dist(step, target) >= cur_dist)
			return step
	return null

/proc/_archer_has_firing_lane(turf/from, atom/target)
	var/turf/tt = get_turf(target)
	if(!isturf(from) || !tt)
		return FALSE
	for(var/turf/T in getline(from, tt))
		if(T == from || T == tt)
			continue
		if(T.is_blocked_turf(exclude_mobs = TRUE))
			return FALSE
	return TRUE

/proc/_archer_firing_lane_turf(mob/living/carbon/human/pawn, atom/target)
	var/list/dirs = GLOB.alldirs.Copy()
	shuffle_inplace(dirs)
	for(var/dir in dirs)
		var/turf/probe = get_turf(pawn)
		for(var/i in 1 to ARCHER_NPC_LANE_SEARCH)
			var/turf/next = get_step(probe, dir)
			if(!next || next.is_blocked_turf(exclude_mobs = TRUE))
				break
			probe = next
			if(_archer_has_firing_lane(probe, target))
				return probe
	return null

/proc/_archer_reposition_turf(mob/living/carbon/human/pawn, atom/target)
	var/cur_dist = get_dist(pawn, target)
	var/list/dirs = GLOB.alldirs.Copy()
	dirs -= get_dir(pawn, target)
	dirs -= get_dir(target, pawn)
	shuffle_inplace(dirs)
	for(var/dir in dirs)
		var/turf/best = null
		var/turf/probe = get_turf(pawn)
		for(var/i in 1 to rand(2, 3))
			var/turf/next = get_step(probe, dir)
			if(!next || next.is_blocked_turf(exclude_mobs = TRUE))
				break
			best = next
			probe = next
		if(best && get_dist(best, target) >= cur_dist && get_dist(best, target) <= ARCHER_NPC_SHOOT_RANGE)
			return best
	return null

/proc/_archer_los_turf(mob/living/carbon/human/pawn, atom/target)
	var/list/dirs = GLOB.alldirs.Copy()
	dirs -= get_dir(pawn, target)
	dirs -= get_dir(target, pawn)
	shuffle_inplace(dirs)
	for(var/dir in dirs)
		var/turf/probe = get_turf(pawn)
		for(var/i in 1 to 3)
			var/turf/next = get_step(probe, dir)
			if(!next || next.is_blocked_turf(exclude_mobs = TRUE))
				break
			probe = next
			if(get_dist(probe, target) > ARCHER_NPC_SHOOT_RANGE)
				break
			if(can_see(probe, target, ARCHER_NPC_SHOOT_RANGE))
				return probe
	return null

/proc/_bow_draw_slowdown(obj/item/gun/ballistic/revolver/grenadelauncher/bow)
	for(var/datum/intent/intent_type as anything in bow.possible_item_intents)
		if(!ispath(intent_type, /datum/intent))
			continue
		var/slow = initial(intent_type.charging_slowdown)
		if(slow)
			return slow
	return 0

/proc/_find_archer_bow(mob/living/carbon/human/pawn)
	var/obj/item/active = pawn.get_active_held_item()
	if(istype(active, /obj/item/gun/ballistic/revolver/grenadelauncher))
		return active
	var/obj/item/inactive = pawn.get_inactive_held_item()
	if(istype(inactive, /obj/item/gun/ballistic/revolver/grenadelauncher))
		return inactive
	for(var/obj/item/worn in pawn.get_equipped_items())
		if(istype(worn, /obj/item/gun/ballistic/revolver/grenadelauncher))
			return worn
	return null

/proc/_find_archer_quiver(mob/living/carbon/human/pawn)
	var/obj/item/quiver/fallback = null
	for(var/obj/item/quiver/Q in pawn.get_equipped_items())
		if(length(Q.arrows))
			return Q
		fallback ||= Q
	return fallback

/proc/_draw_into_hand(mob/living/carbon/human/pawn, obj/item/it, active = TRUE)
	var/was_worn = (it.loc == pawn)
	if(was_worn)
		pawn.temporarilyRemoveItemFromInventory(it, force = TRUE)
	. = active ? pawn.put_in_active_hand(it) : pawn.put_in_inactive_hand(it)
	if(!. && was_worn && it.loc == pawn)
		pawn.dropItemToGround(it, TRUE)

/proc/_enter_bow_stance(mob/living/carbon/human/pawn, obj/item/gun/ballistic/revolver/grenadelauncher/bow)
	var/is_sling = istype(bow, /obj/item/gun/ballistic/revolver/grenadelauncher/sling)
	var/obj/item/active = pawn.get_active_held_item()
	if(active && active != bow && !istype(active, /obj/item/gun/ballistic/revolver/grenadelauncher))
		_stash_melee_weapon(pawn, active, remember = TRUE)
	if(!is_sling)
		var/obj/item/offhand = pawn.get_inactive_held_item()
		if(offhand && offhand != bow && !istype(offhand, /obj/item/gun/ballistic/revolver/grenadelauncher))
			_stash_melee_weapon(pawn, offhand, remember = FALSE)
	if(pawn.get_active_held_item() != bow)
		_draw_into_hand(pawn, bow, active = TRUE)

/proc/_stash_melee_weapon(mob/living/carbon/human/pawn, obj/item/weapon, remember = TRUE)
	var/stashed = FALSE
	if(pawn.belt)
		for(var/slot in list(SLOT_BELT_R, SLOT_BELT_L))
			if(!pawn.get_item_by_slot(slot) && pawn.equip_to_slot_if_possible(weapon, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
				stashed = TRUE
				break
	if(!stashed)
		pawn.dropItemToGround(weapon, TRUE, TRUE)
	if(remember)
		pawn.ai_bb_set(AIBLK_ARCHER_NPC_STASHED_WEAPON, weapon)

/proc/_restore_stashed_weapon(mob/living/carbon/human/pawn)
	pawn.remove_movespeed_modifier(MOVESPEED_ID_CHARGING)
	pawn.ai_bb_clear(AIBLK_ARCHER_NPC_REPOSITION_TURF)
	var/obj/item/stashed = pawn.ai_bb_get(AIBLK_ARCHER_NPC_STASHED_WEAPON)
	if(QDELETED(stashed))
		pawn.ai_bb_clear(AIBLK_ARCHER_NPC_STASHED_WEAPON)
		return
	var/obj/item/held = pawn.get_active_held_item()
	if(istype(held, /obj/item/gun/ballistic/revolver/grenadelauncher)) // never drop the bow: it must stay in inventory to re-draw
		var/stowed = FALSE
		if(pawn.belt)
			for(var/slot in list(SLOT_BELT_R, SLOT_BELT_L))
				if(!pawn.get_item_by_slot(slot) && pawn.equip_to_slot_if_possible(held, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
					stowed = TRUE
					break
		if(!stowed && !pawn.get_inactive_held_item())
			_draw_into_hand(pawn, held, active = FALSE)
			stowed = TRUE
		if(!stowed)
			return
	_draw_into_hand(pawn, stashed, active = TRUE)
	pawn.ai_bb_clear(AIBLK_ARCHER_NPC_STASHED_WEAPON)

/proc/_quiver_has_ammo(mob/living/carbon/human/pawn)
	for(var/obj/item/quiver/Q in pawn.get_equipped_items())
		if(length(Q.arrows))
			return TRUE
	return FALSE

/proc/_reload_crossbow(mob/living/carbon/human/pawn, obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/bow, atom/target)
	pawn.ai_hold_position()
	pawn.face_atom(target)
	if(!bow.cocked)
		if(pawn.doing)
			return FALSE
		if(bow.cock_sound)
			playsound(pawn, bow.cock_sound, 100, FALSE)
		pawn.ai_root?.blackboard[AIBLK_RELOADING] = TRUE
		var/cocked = do_after(pawn, bow.get_npc_chargetime(pawn), pawn, progress = FALSE)
		pawn.ai_root?.blackboard -= AIBLK_RELOADING
		if(!cocked)
			return FALSE
		bow.cocked = TRUE
		bow.update_icon()
	. = _chamber_from_quiver(pawn, bow)
	if(. && bow.load_sound)
		playsound(pawn, bow.load_sound, bow.load_sound_volume, bow.load_sound_vary)

/proc/_chamber_from_quiver(mob/living/carbon/human/pawn, obj/item/gun/ballistic/revolver/grenadelauncher/bow)
	if(bow.chambered)
		return TRUE
	var/wanted_caliber = bow.magazine?.caliber
	for(var/obj/item/quiver/Q in pawn.get_equipped_items())
		for(var/obj/item/ammo_casing/arrow in Q.arrows)
			if(wanted_caliber && arrow.caliber != wanted_caliber)
				continue
			Q.arrows -= arrow
			Q.update_icon()
			arrow.newshot()
			arrow.forceMove(bow)
			bow.chambered = arrow
			bow.update_icon()
			return TRUE
	return FALSE

/proc/_loose_arrow(mob/living/carbon/human/pawn, atom/target, obj/item/gun/ballistic/revolver/grenadelauncher/bow, turf/locked_turf)
	var/atom/aim_at = target
	if(locked_turf)
		aim_at = pawn.get_ranged_lead_turf(target, locked_turf, bow.chambered?.BB?.speed) || target
	var/should_arc = FALSE
	var/turf/pt = get_turf(pawn)
	var/turf/tt = get_turf(aim_at)
	if(pt && tt)
		for(var/turf/T in getline(pt, tt))
			if(T == pt || T == tt)
				continue
			for(var/mob/living/M in T)
				if(M == pawn || M == target || M.stat == DEAD)
					continue
				if(pawn.faction_check_mob(M))
					should_arc = TRUE
					break
			if(should_arc)
				break
	bow.npc_force_arc = should_arc
	if(should_arc)
		aim_at = pawn.scatter_aim_turf(get_turf(aim_at), target, rand(1, ARCHER_NPC_ARC_MISS_TILES)) || aim_at
	var/bonus_spread = 0
	if(!HAS_TRAIT(pawn, TRAIT_CONJURED_SUMMON))
		bonus_spread = ARCHER_NPC_BASE_SPREAD + (max(0, ARCHER_NPC_SPREAD_BASELINE - pawn.STAPER) * ARCHER_NPC_SPREAD_PER_POINT)
	bow.process_fire(aim_at, pawn, TRUE, null, "", bonus_spread)
	bow.npc_force_arc = FALSE
