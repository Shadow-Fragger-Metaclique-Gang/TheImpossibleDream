/// Sets the move goal
/mob/living/proc/ai_move_toward(atom/goal)
	if(ai_root)
		ai_root.blackboard[AIBLK_MOVE_GOAL] = goal

/// Clears the move goal and path
/mob/living/proc/ai_hold_position()
	if(!ai_root)
		return
	ai_root.blackboard -= AIBLK_MOVE_GOAL
	if(ai_root.path || ai_root.move_destination || ai_root.path_request_id)
		clear_ai_path()

/// Checks for a bow and quiver, cached
/mob/living/carbon/human/proc/npc_archer_equipment_valid()
	if(world.time < ai_bb_get(AIBLK_ARCHER_NPC_EQUIPMENT_CACHE_EXPIRY))
		var/obj/item/gun/ballistic/revolver/grenadelauncher/cached_bow = ai_bb_get(AIBLK_ARCHER_NPC_BOW)
		var/obj/item/quiver/cached_quiver = ai_bb_get(AIBLK_ARCHER_NPC_QUIVER)
		if(QDELETED(cached_bow) || QDELETED(cached_quiver) || cached_bow.loc != src || cached_quiver.loc != src)
			npc_archer_clear_equipment()
			return FALSE
		return TRUE

	npc_archer_clear_equipment()

	// The AI inventory manager doesn't register items equipped before it was created, so check the hands and worn slots directly.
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

/// Returns the arrow to pick up
/mob/living/carbon/human/proc/npc_arrow_wanted()
	if(ai_root.order || !npc_archer_equipment_valid())
		return null
	var/obj/item/quiver/Q = ai_bb_get(AIBLK_ARCHER_NPC_QUIVER)

	if(Q.get_current_weight() >= (Q.max_storage - ARCHER_NPC_SCAVENGE_RESERVE))
		return null
	var/mob/living/threat = ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(isliving(threat) && threat.stat != DEAD)
		var/threat_dist = get_flat_dist(src, threat)
		if(threat_dist <= ARCHER_NPC_SCAVENGE_SAFE_DIST)
			return null
		if(npc_in_shot_range(get_turf(src), get_turf(threat)) && length(Q.arrows) >= ARCHER_NPC_SCAVENGE_COMBAT_FLOOR)
			return null
	if(!ai_bb_get(AIBLK_ARCHER_NPC_TARGET_ARROW))
		var/obj/item/arrow = _find_nearby_arrow(src, Q, isliving(threat) && threat.stat != DEAD && length(Q.arrows))
		if(!arrow)
			return null
		ai_bb_set(AIBLK_ARCHER_NPC_TARGET_ARROW, arrow)

	AI_THINK(src, "SCAVENGE: quiver [Q.get_current_weight()]/[Q.max_storage] (cap [Q.max_storage - ARCHER_NPC_SCAVENGE_RESERVE]), [length(Q.arrows)] loose - going for [ai_bb_get(AIBLK_ARCHER_NPC_TARGET_ARROW)]")
	return ai_bb_get(AIBLK_ARCHER_NPC_TARGET_ARROW)

/proc/_find_nearby_arrow(mob/living/carbon/human/pawn, obj/item/quiver/Q, under_threat = FALSE)
	var/list/shunned = pawn.ai_bb_get(AIBLK_LOOT_BLACKLIST)
	for(var/obj/item/ammo_casing/arrow in view(ARCHER_NPC_ARROW_SEARCH_RANGE, pawn))
		if(!isturf(arrow.loc) || !pawn.npc_in_post(arrow.loc) || (shunned && (arrow in shunned)))
			continue
		if(under_threat && pawn.npc_gap_between(get_turf(pawn), arrow.loc))
			continue
		if(istype(arrow, Q.allowed_ammo_type))
			return arrow
	return null

/// Puts an arrow in our quiver
/mob/living/carbon/human/proc/npc_retrieve_arrow(obj/item/ammo_casing/arrow)
	if(!arrow || QDELETED(arrow) || !isturf(arrow.loc))
		return FALSE

	if(!CanReach(arrow))
		AI_THINK(src, "SCAVENGE: can't reach [arrow], dropping it")
		return FALSE

	// The cached quiver may have been unequipped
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

/// Checks if we want to shoot
/mob/living/carbon/human/proc/npc_bow_wanted()
	if(!npc_archer_equipment_valid())
		return FALSE
	var/atom/target = ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(!isliving(target))
		ai_bb_clear(AIBLK_ARCHER_NPC_MELEEING)
		npc_put_bow_away()
		return FALSE

	var/obj/item/quiver/Q = ai_bb_get(AIBLK_ARCHER_NPC_QUIVER)
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = ai_bb_get(AIBLK_ARCHER_NPC_BOW)
	if(!length(Q?.arrows) && !bow?.chambered)
		AI_THINK(src, "BOW: out of arrows - falling back to melee")
		npc_put_bow_away()
		return FALSE

	var/mob/living/close_foe = npc_close_foe()
	if(close_foe)
		ai_bb_set(AIBLK_ARCHER_NPC_MELEEING, TRUE)
		if(close_foe != target)
			ai_bb_set(AIBLK_HIGHEST_THREAT_MOB, close_foe)
			ai_bb_set(AIBLK_BASIC_MOB_CURRENT_TARGET, close_foe)
		npc_put_bow_away()
		return FALSE
	ai_bb_clear(AIBLK_ARCHER_NPC_MELEEING)

	if(isturf(target.loc) && target.z != z)
		if(npc_engages_level(target))
			return TRUE
		npc_put_bow_away()
		return FALSE
	return TRUE

/// Enters the bow stance
/mob/living/carbon/human/proc/npc_bow_setup(mob/living/target)
	if(!isliving(target))
		return FALSE
	if(incapacitated())
		return FALSE

	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = _find_archer_bow(src)
	if(!bow)
		AI_THINK(src, "BOW-STANCE: _find_archer_bow found nothing (bow not in hands/worn)")
		return FALSE

	if(!npc_draw_bow(bow))
		AI_THINK(src, "BOW-STANCE: could not draw [bow], holding [get_active_held_item() || "nothing"] and [get_inactive_held_item() || "nothing"]")
		return FALSE

	var/turf/retreat
	if((!isturf(target.loc) || target.z == z) && get_dist(src, target) <= ARCHER_NPC_KITE_RANGE)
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
		if(ai_bb_get(AIBLK_ARCHER_NPC_NEXT_SHOT) < world.time) // If this is in the future, the bow is already being drawn
			ai_bb_set(AIBLK_ARCHER_NPC_NEXT_SHOT, world.time + bow.get_npc_chargetime(src))
	return TRUE

/// Runs one step of the bow fight
/mob/living/carbon/human/proc/npc_bow_step(mob/living/target)
	if(incapacitated())
		return FALSE

	if(!isliving(target) || target.stat == DEAD)
		return FALSE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = get_active_held_item()
	if(!istype(bow))
		bow = _find_archer_bow(src)
		if(!bow || !npc_draw_bow(bow))
			return FALSE
	if(Adjacent(target))
		return FALSE

	var/turf/here = get_turf(src)
	var/turf/mark = get_turf(target)
	if(!here || !mark)
		return FALSE
	var/same_level = mark.z == here.z
	var/dist = same_level ? get_dist(src, target) : INFINITY
	var/is_crossbow = istype(bow, /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow)

	if(!bow.chambered)
		if(is_crossbow)
			if(!_quiver_has_ammo(src))
				return FALSE
			var/obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/crossbow = bow
			if(!crossbow.cocked && !npc_is_cocking(crossbow))
				ai_bb_clear(AIBLK_RELOADING)
				if(dist <= ARCHER_NPC_KITE_RANGE)
					var/turf/room = _archer_retreat_turf(src, target)
					if(room)
						_archer_commit_burst(src, room)
						ai_move_toward(room)
						return TRUE
			_reload_crossbow(src, bow, target)
			return TRUE
		else if(!_chamber_from_quiver(src, bow))
			return FALSE

	face_atom(target)

	var/has_shot = npc_straight_shot(target, here)
	var/arc_level = has_shot ? 0 : npc_arc_level(bow, target, here)
	has_shot ||= arc_level
	var/next_shot = ai_bb_get(AIBLK_ARCHER_NPC_NEXT_SHOT)
	var/relocating = npc_is_relocating(here)
	if(arc_level && !relocating && ai_bb_get(AIBLK_ARCHER_NPC_LANE_SOUGHT) != next_shot)
		ai_bb_set(AIBLK_ARCHER_NPC_LANE_SOUGHT, next_shot)
		relocating = npc_firing_spot(bow, target, here, TRUE)
		if(!relocating && dist > ARCHER_NPC_JUKE_MIN_DIST)
			relocating = _archer_reposition_turf(src, target, bow)
			if(relocating)
				_archer_commit_burst(src, relocating)

	if(has_shot && !(arc_level && relocating) && world.time >= next_shot + (arc_level ? bow.get_npc_arc_delay(src) : 0))
		var/release_at = ai_bb_get(AIBLK_ARCHER_NPC_AIM_RELEASE)
		var/turf/aimed = ai_bb_get(AIBLK_ARCHER_NPC_AIM_LOCK_TURF)
		if(!release_at || aimed?.z != mark.z)
			ai_bb_set(AIBLK_ARCHER_NPC_AIM_LOCK_TURF, mark)
			ai_bb_set(AIBLK_ARCHER_NPC_AIM_RELEASE, world.time + get_ranged_aim_window())
		else if(world.time >= release_at)
			_loose_arrow(src, target, bow, aimed, arc_level)
			ai_bb_clear(AIBLK_ARCHER_NPC_AIM_LOCK_TURF)
			ai_bb_clear(AIBLK_ARCHER_NPC_AIM_RELEASE)
			if(is_crossbow)
				ai_bb_set(AIBLK_ARCHER_NPC_NEXT_SHOT, world.time)
			else
				ai_bb_set(AIBLK_ARCHER_NPC_NEXT_SHOT, world.time + bow.get_npc_chargetime(src))
			if(!arc_level && dist > ARCHER_NPC_JUKE_MIN_DIST)
				var/turf/juke = _archer_reposition_turf(src, target, same_level ? null : bow)
				if(juke)
					_archer_commit_burst(src, juke)

	var/draw_slow = _bow_draw_slowdown(bow)
	if(draw_slow && !is_crossbow)
		add_movespeed_modifier(MOVESPEED_ID_CHARGING, update = TRUE, priority = 100, override = TRUE, multiplicative_slowdown = draw_slow, movetypes = GROUND)
	else
		remove_movespeed_modifier(MOVESPEED_ID_CHARGING)

	if(!has_shot)
		ai_bb_clear(AIBLK_ARCHER_NPC_AIM_LOCK_TURF)
		ai_bb_clear(AIBLK_ARCHER_NPC_AIM_RELEASE)
		var/keeps_ground = npc_keeps_ground(mark)
		var/turf/spot
		if(keeps_ground || !same_level || dist <= ARCHER_NPC_SHOOT_RANGE)
			spot = npc_firing_spot(bow, target, here)
		if(spot)
			ai_move_toward(spot)
			return TRUE
		if(keeps_ground)
			if(npc_in_post(here))
				ai_hold_position()
			else
				ai_move_toward(post)
			return TRUE
		if(dist > ARCHER_NPC_KITE_RANGE)
			ai_move_toward(target)
			return TRUE
	var/turf/juke_to = ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_TURF)
	if(juke_to && world.time < ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_UNTIL) && get_turf(src) != juke_to && !juke_to.is_blocked_turf(exclude_mobs = TRUE))
		ai_move_toward(juke_to)
		return TRUE
	if(juke_to)
		_archer_end_burst(src, dist > ARCHER_NPC_KITE_FLOOR)

	var/plant_until = ai_bb_get(AIBLK_ARCHER_NPC_HOLD_UNTIL)
	if(plant_until && dist > ARCHER_NPC_KITE_FLOOR)
		if(world.time < plant_until)
			ai_hold_position()
			return TRUE
		ai_bb_clear(AIBLK_ARCHER_NPC_HOLD_UNTIL)

	if(dist > ARCHER_NPC_KITE_RANGE)
		ai_hold_position() // Far enough away to stand and shoot
		return TRUE
	var/turf/retreat = _archer_retreat_turf(src, target)
	if(retreat)
		_archer_commit_burst(src, retreat)
		ai_move_toward(retreat)
	else
		ai_hold_position() // No turf to retreat to, so stand and shoot
	return TRUE

/// Exits the bow stance
/mob/living/carbon/human/proc/npc_bow_end()
	ai_bb_clear(AIBLK_ARCHER_NPC_AIM_LOCK_TURF)
	ai_bb_clear(AIBLK_ARCHER_NPC_AIM_RELEASE)
	ai_bb_clear(AIBLK_ARCHER_NPC_HOLD_UNTIL)
	ai_bb_clear(AIBLK_RELOADING)
	_archer_end_burst(src, FALSE)
	npc_put_bow_away()

/mob/living/carbon/human/proc/npc_is_cocking(obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/bow)
	var/done_at = ai_bb_get(AIBLK_RELOADING)
	return done_at && ai_bb_get(AIBLK_RELOADING_TURF) == loc && ai_bb_get(AIBLK_LAST_HIT_TIME) < done_at - bow.get_npc_chargetime(src)

GLOBAL_DATUM_INIT(arrow_probe, /obj/projectile/bullet, new)

/proc/get_open_above(turf/spot)
	var/turf/above = GET_TURF_ABOVE(spot)
	return isopenspace(above) ? above : null

/proc/is_open_between(turf/top, turf/bottom)
	while(top?.z > bottom.z)
		if(!isopenspace(top))
			return FALSE
		top = GET_TURF_BELOW(top)
	return top == bottom

/mob/living/proc/npc_engages_level(atom/foe)
	return FALSE

/mob/living/carbon/human/npc_engages_level(atom/foe)
	return isliving(foe) && npc_shoots_levels() && (npc_perceives(foe, ai_root.sight_range()) || ai_root.just_saw(foe))

/mob/living/proc/npc_add_level_targets(list/into, range)
	return

/mob/living/carbon/human/npc_add_level_targets(list/into, range)
	if(!npc_shoots_levels())
		return
	var/turf/level = GET_TURF_BELOW(get_turf(src))
	while(level)
		for(var/mob/living/below as anything in SSspatial_grid.living_mobs_in_square(level, range))
			if(isturf(below.loc))
				into |= below
		level = GET_TURF_BELOW(level)
	for(var/key in list(AIBLK_PURSUIT_SEEN_TARGET, AIBLK_LAST_ATTACKER))
		var/mob/living/known = ai_root.blackboard[key]
		if(isliving(known) && !QDELETED(known) && known.z >= z && npc_perceives(known, range))
			into |= known

/mob/living/carbon/human/proc/npc_shoots_levels()
	if(!npc_is_archer() || !npc_archer_equipment_valid())
		return FALSE
	var/obj/item/gun/ballistic/revolver/grenadelauncher/bow = ai_bb_get(AIBLK_ARCHER_NPC_BOW)
	var/obj/item/quiver/quiver = ai_bb_get(AIBLK_ARCHER_NPC_QUIVER)
	return bow.has_arc_mode() && (bow.chambered || length(quiver.arrows))

/mob/living/carbon/human/proc/npc_knows(mob/living/foe)
	var/list/board = ai_root.blackboard
	if(ai_root.ordered_target == foe || board[AIBLK_PURSUIT_SEEN_TARGET] == foe)
		return TRUE
	return board[AIBLK_LAST_ATTACKER] == foe && world.time - board[AIBLK_LAST_ATTACKED_AT] <= ARCHER_NPC_GRUDGE_TIME

/mob/living/carbon/human/proc/npc_shot_at(mob/living/shooter)
	if(shooter.z <= z || faction_check_mob(shooter) || !npc_shoots_levels())
		return
	ai_root.blackboard[AIBLK_LAST_ATTACKER] = shooter
	ai_root.blackboard[AIBLK_LAST_ATTACKED_AT] = world.time
	ai_root.nudge_scan_ready()
	ai_wake_for_combat()

/mob/living/carbon/human/npc_perceives(atom/target, range)
	. = ..()
	if(. || QDELETED(target) || !isliving(target) || !isturf(target.loc) || !npc_shoots_levels())
		return
	var/turf/here = get_turf(src)
	var/turf/there = get_turf(target)
	if(!here || !there || get_flat_dist(here, there) > range)
		return FALSE
	var/known = npc_knows(target)
	if(!known && there.z >= here.z)
		return FALSE
	var/level = npc_level_over(here, there, target, FALSE)
	return level && (known || (level == here.z && npc_notices(target)))

/mob/living/carbon/human/proc/npc_can_stand(turf/spot)
	return spot && !spot.is_blocked_turf(exclude_mobs = TRUE) && spot.can_traverse_safely(src) && npc_in_post(spot)

/mob/living/proc/npc_in_post(turf/spot)
	return TRUE

/mob/living/carbon/human/npc_in_post(turf/spot)
	if(!npc_is_posted())
		return TRUE
	post_area ||= find_patrol_area(post, src)
	return post_area[spot]

/mob/living/carbon/human/proc/npc_is_posted()
	return post && npc_is_archer()

/mob/living/proc/npc_on_patrol()
	return FALSE

/mob/living/carbon/human/npc_on_patrol()
	if(!ai_root || ai_root.order || !npc_is_posted())
		return FALSE
	var/list/blackboard = ai_root.blackboard
	if(blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] || blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC] || blackboard[AIBLK_BASIC_MOB_FLEEING])
		return FALSE
	return npc_in_post(get_turf(src))

/mob/living/proc/npc_shut_door_behind(turf/left)
	return

/mob/living/carbon/human/npc_shut_door_behind(turf/left)
	if(!npc_on_patrol())
		return
	var/obj/structure/mineral_door/door = locate() in left
	if(door?.door_opened && !door.isSwitchingStates)
		INVOKE_ASYNC(door, TYPE_PROC_REF(/obj/structure/mineral_door, Close))

/proc/patrol_loop(list/region, clockwise)
	. = list()
	var/list/turf/open_spots = list()
	var/low_x = INFINITY
	var/low_y = INFINITY
	var/high_x = 0
	var/high_y = 0
	for(var/turf/spot as anything in region)
		if(spot.is_blocked_turf(TRUE))
			continue
		open_spots += spot
		low_x = min(low_x, spot.x)
		low_y = min(low_y, spot.y)
		high_x = max(high_x, spot.x)
		high_y = max(high_y, spot.y)
	if(!length(open_spots))
		return
	var/mid_x = round((low_x + high_x) / 2)
	var/mid_y = round((low_y + high_y) / 2)
	var/list/marks = list(low_x, low_y, mid_x, low_y, high_x, low_y, high_x, mid_y, high_x, high_y, mid_x, high_y, low_x, high_y, low_x, mid_y)
	for(var/corner in 1 to 8)
		var/mark = (clockwise ? corner : 9 - corner) * 2 - 1
		var/turf/nearest
		var/nearest_gap = INFINITY
		for(var/turf/spot as anything in open_spots)
			var/gap = abs(spot.x - marks[mark]) + abs(spot.y - marks[mark + 1])
			if(gap < nearest_gap)
				nearest = spot
				nearest_gap = gap
		. |= nearest

/mob/living/carbon/human/proc/npc_set_patrol_pace()
	var/strolling = npc_on_patrol()
	if(strolling == patrol_pace)
		return
	patrol_pace = strolling
	if(strolling)
		add_movespeed_modifier(MOVESPEED_ID_NPC_PATROL, TRUE, 100, override = TRUE, multiplicative_slowdown = NPC_PATROL_SLOWDOWN)
	else
		remove_movespeed_modifier(MOVESPEED_ID_NPC_PATROL)

/mob/living/proc/npc_keeps_ground(turf/mark)
	return FALSE

/mob/living/carbon/human/npc_keeps_ground(turf/mark)
	if(!mark || ai_root?.order)
		return FALSE
	if(npc_is_posted())
		return !npc_in_post(mark)
	var/turf/here = get_turf(src)
	if(!here || mark.z > here.z || !npc_shoots_levels())
		return FALSE
	return mark.z < here.z || (npc_gap_between(here, mark) && !npc_sees_opening(here, mark))

/mob/living/carbon/human/proc/npc_gap_between(turf/from, turf/mark)
	for(var/turf/crossed as anything in getline(from, mark))
		if(!crossed.density && !crossed.can_traverse_safely(src))
			return TRUE
	return FALSE

/mob/living/carbon/human/proc/npc_sees_opening(turf/here, turf/mark)
	if(world.time < ai_bb_get(AIBLK_ARCHER_NPC_OPENING_CHECK_AT))
		return ai_bb_get(AIBLK_ARCHER_NPC_OPENING_SEEN)
	var/seen = npc_sees_route(here, mark)
	ai_bb_set(AIBLK_ARCHER_NPC_OPENING_CHECK_AT, world.time + ARCHER_NPC_OPENING_CHECK)
	ai_bb_set(AIBLK_ARCHER_NPC_OPENING_SEEN, seen)
	return seen

/mob/living/carbon/human/proc/npc_sees_route(turf/here, turf/mark)
	var/range = ai_root.sight_range()
	var/list/route = nav_native_path(src, mark, range * 2)
	if(!length(route))
		return FALSE
	var/turf/last = here
	for(var/turf/crossed as anything in route)
		if(crossed.z != here.z || get_dist(last, crossed) > 1 || get_dist(here, crossed) > range || los_blocked(here, crossed, TRUE))
			return FALSE
		last = crossed
	return TRUE

/turf/proc/is_walled()
	return density || (locate(/obj/structure/mineral_door) in src) || (locate(/obj/structure/bars) in src) || (locate(/obj/structure/roguewindow) in src)

/proc/is_wall_beside(turf/spot, direction)
	var/turf/beside = get_step(spot, direction)
	return !beside || beside.is_walled()

/turf/proc/is_narrow_passage()
	return (is_wall_beside(src, NORTH) && is_wall_beside(src, SOUTH)) || (is_wall_beside(src, EAST) && is_wall_beside(src, WEST))

/proc/find_patrol_area(turf/post, mob/living/walker)
	var/list/area = list()
	area[post] = TRUE
	var/in_passage = !!post.is_narrow_passage()
	var/half = NPC_PATROL_SPAN / 2
	var/index = 0
	while(++index <= length(area))
		var/turf/here = area[index]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(!next || area[next] || next.x < post.x - half || next.x >= post.x + half || next.y < post.y - half || next.y >= post.y + half)
				continue
			if(next.is_blocked_turf(exclude_mobs = TRUE) || !next.can_traverse_safely(walker))
				continue
			if((locate(/obj/structure/mineral_door) in next) || (locate(/obj/structure/stairs) in next) || !!next.is_narrow_passage() != in_passage)
				continue
			area[next] = TRUE
	return area

/mob/living/carbon/human/proc/npc_patrol(datum/behavior_tree/node/parallel/root/root, list/blackboard)
	if(!npc_is_posted() || root.order)
		return
	var/away = !npc_in_post(get_turf(src))
	if(world.time < blackboard[AIBLK_PATROL_AT] && !(away && blackboard[AIBLK_WANDER_POINT] != post))
		return
	blackboard[AIBLK_PATROL_AT] = world.time + rand(10 SECONDS, 25 SECONDS)
	var/turf/destination = away ? post : pick(post_area)
	if(away || npc_can_stand(destination))
		root.set_blackboard_key(AIBLK_WANDER_POINT, destination)

/mob/living/carbon/human/proc/npc_is_relocating(turf/here)
	var/turf/spot = ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_TURF)
	return spot && spot != here && world.time < ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_UNTIL)

/mob/living/carbon/human/proc/npc_in_shot_range(turf/from, turf/mark)
	return from && mark && get_flat_dist(from, mark) <= (mark.z < from.z ? ai_root.sight_range() : ARCHER_NPC_SHOOT_RANGE)

/mob/living/carbon/human/proc/npc_has_shot(mob/living/target)
	if(!npc_shoots_levels())
		return FALSE
	var/turf/here = get_turf(src)
	return npc_straight_shot(target, here) || npc_arc_level(ai_bb_get(AIBLK_ARCHER_NPC_BOW), target, here)

/mob/living/carbon/human/proc/npc_straight_shot(mob/living/target, turf/from)
	var/turf/mark = get_turf(target)
	if(!npc_in_shot_range(from, mark))
		return FALSE
	return mark.z == from.z ? npc_lane_clear(from, mark, target, TRUE) : npc_slope_clear(from, mark, target)

/mob/living/carbon/human/proc/npc_slope_clear(turf/from, turf/mark, mob/living/target)
	var/length = get_dist_euclidian(from, mark)
	var/moves = round(length, 1)
	if(!moves)
		return FALSE
	var/going_down = mark.z < from.z
	var/levels = abs(mark.z - from.z)
	var/turning = max(0, min(round(moves / 2), moves - levels - 1))
	var/turf/spot = from
	if(!going_down)
		for(var/i in 1 to levels - moves + 1)
			spot = get_open_above(spot)
			if(!spot)
				return FALSE
	for(var/flown in 0 to ceil(length) - 1)
		var/part = min((flown + 1) / length, 1)
		var/exact_x = from.x + (mark.x - from.x) * part
		var/exact_y = from.y + (mark.y - from.y) * part
		var/turf/next = locate(round(exact_x, 1), round(exact_y, 1), spot.z)
		if(next == mark)
			return TRUE
		if((next != spot && !npc_shot_crosses(next, spot, target, TRUE)) || npc_shot_grazes_ally(exact_x, exact_y, spot.z, target))
			return FALSE
		spot = next
		if(flown < turning || spot.z == mark.z)
			continue
		for(var/i in 1 to ceil(abs(mark.z - spot.z) / max(moves - flown - 1, 1)))
			var/turf/passage = going_down ? (isopenspace(spot) ? GET_TURF_BELOW(spot) : null) : get_open_above(spot)
			if(!passage)
				break
			if(passage == mark)
				return TRUE
			if(passage.is_blocked_turf() || passage.opacity)
				return FALSE
			spot = passage
	return FALSE

/mob/living/carbon/human/proc/npc_arc_level(obj/item/gun/ballistic/revolver/grenadelauncher/bow, mob/living/target, turf/from)
	var/turf/mark = get_turf(target)
	if(!from || !mark || !bow.has_arc_mode() || !get_flat_dist(from, mark) || !npc_in_shot_range(from, mark))
		return 0
	return npc_level_over(from, mark, target, TRUE)

/mob/living/carbon/human/proc/npc_level_over(turf/from, turf/mark, mob/living/target, for_arrow)
	var/turf/overhead = from
	while(overhead && overhead.z < mark.z)
		overhead = get_open_above(overhead)
	if(!overhead)
		return 0
	var/turf/drop = locate(mark.x, mark.y, overhead.z)
	if(!is_open_between(drop, mark))
		return 0
	while(overhead && drop)
		if(for_arrow ? npc_lane_clear(overhead, drop, target, FALSE) : !los_blocked(overhead, drop, TRUE))
			return overhead.z
		overhead = get_open_above(overhead)
		drop = get_open_above(drop)
	return 0

/mob/living/carbon/human/proc/npc_lane_clear(turf/from, turf/mark, mob/living/target, allies_block)
	var/px = from.x
	var/py = from.y
	var/dx = abs(mark.x - px)
	var/dy = abs(mark.y - py)
	var/step_x = SIGN(mark.x - px)
	var/step_y = SIGN(mark.y - py)
	var/length = max(dx, dy)
	var/x_error = length >> 1
	var/y_error = length >> 1
	var/turf/last = from
	for(var/i in 1 to length - 1)
		x_error += dx
		if(x_error >= length)
			x_error -= length
			px += step_x
		y_error += dy
		if(y_error >= length)
			y_error -= length
			py += step_y
		var/turf/crossed = locate(px, py, from.z)
		if(!npc_shot_crosses(crossed, last, target, allies_block))
			return FALSE
		if(allies_block && npc_shot_grazes_ally(from.x + (mark.x - from.x) * i / length, from.y + (mark.y - from.y) * i / length, from.z, target))
			return FALSE
		last = crossed
	return TRUE

/mob/living/carbon/human/proc/npc_shot_grazes_ally(exact_x, exact_y, level, mob/living/target)
	var/near_x = round(exact_x, 1)
	var/near_y = round(exact_y, 1)
	var/off_x = exact_x - near_x
	var/off_y = exact_y - near_y
	if(abs(off_x) > ARCHER_NPC_LANE_MARGIN && npc_ally_stands_at(locate(near_x + SIGN(off_x), near_y, level), target))
		return TRUE
	return abs(off_y) > ARCHER_NPC_LANE_MARGIN && npc_ally_stands_at(locate(near_x, near_y + SIGN(off_y), level), target)

/mob/living/carbon/human/proc/npc_ally_stands_at(turf/spot, mob/living/target)
	for(var/mob/living/bystander in spot)
		if(bystander != src && bystander != target && bystander.density && bystander.stat != DEAD && faction_check_mob(bystander))
			return TRUE
	return FALSE

/mob/living/carbon/human/proc/npc_shot_crosses(turf/crossed, turf/last, mob/living/target, allies_block)
	if(!crossed || crossed.opacity || !crossed.CanPass(GLOB.arrow_probe, last))
		return FALSE
	for(var/atom/movable/thing as anything in crossed)
		if(thing.opacity)
			return FALSE
		if(!thing.density)
			continue
		if(!isliving(thing) && !thing.CanPass(GLOB.arrow_probe, last))
			return FALSE
	return !allies_block || !npc_ally_stands_at(crossed, target)

/mob/living/carbon/human/proc/npc_arc_mark(turf/aim, arc_level)
	var/turf/drop = locate(aim.x, aim.y, arc_level)
	if(!is_open_between(drop, aim))
		return null
	return arc_level > max(aim.z, z) ? drop : aim

/mob/living/carbon/human/proc/npc_walk_to_spot(turf/here, turf/spot)
	var/steps = abs(spot.x - here.x) + abs(spot.y - here.y)
	ai_bb_set(AIBLK_ARCHER_NPC_REPOSITION_TURF, spot)
	ai_bb_set(AIBLK_ARCHER_NPC_REPOSITION_UNTIL, world.time + ARCHER_NPC_REPOSITION_TIME + steps * max(ARCHER_NPC_BURST_PER_TILE, ai_root.next_move_delay))

/mob/living/carbon/human/proc/npc_wide_mark(turf/aim, atom/target, arc_level)
	var/turf/stray = scatter_aim_turf(aim, target, rand(1, CLAMP(round(get_flat_dist(src, aim) / 2), 1, ARCHER_NPC_ARC_MISS_TILES)))
	return npc_arc_mark(stray, arc_level) || locate(stray.x, stray.y, arc_level)

/mob/living/carbon/human/proc/npc_firing_spot(obj/item/gun/ballistic/revolver/grenadelauncher/bow, mob/living/target, turf/here, straight_only = FALSE)
	if(!straight_only && world.time < ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_UNTIL))
		var/turf/chosen = ai_bb_get(AIBLK_ARCHER_NPC_REPOSITION_TURF)
		if(chosen != here)
			return chosen
	var/turf/mark = get_turf(target)
	var/keeps_distance = mark.z == here.z && get_flat_dist(here, mark) > ARCHER_NPC_KITE_RANGE
	var/turf/spot
	var/first = rand(1, 8)
	var/closed_ways = 0
	for(var/tiles in 1 to ARCHER_NPC_LANE_SEARCH)
		for(var/i in 1 to 8)
			var/way = (first + i) % 8
			if(closed_ways & (1 << way))
				continue
			var/dir = GLOB.alldirs[way + 1]
			var/turf/probe = locate(here.x + ((dir & EAST) ? tiles : 0) - ((dir & WEST) ? tiles : 0), here.y + ((dir & NORTH) ? tiles : 0) - ((dir & SOUTH) ? tiles : 0), here.z)
			if(!npc_can_stand(probe) || (keeps_distance && get_flat_dist(probe, mark) <= ARCHER_NPC_KITE_RANGE))
				closed_ways |= 1 << way
				continue
			if(npc_straight_shot(target, probe))
				npc_walk_to_spot(here, probe)
				return probe
			if(!straight_only && !spot && npc_arc_level(bow, target, probe))
				spot = probe
	if(spot)
		npc_walk_to_spot(here, spot)
		return spot
	if(straight_only)
		return null
	ai_bb_clear(AIBLK_ARCHER_NPC_REPOSITION_TURF)
	ai_bb_set(AIBLK_ARCHER_NPC_REPOSITION_UNTIL, world.time + ARCHER_NPC_REPOSITION_TIME)
	return null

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
		if(!pawn.npc_can_stand(next))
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
		if(!pawn.npc_can_stand(step))
			continue
		if(get_dist(step, target) >= cur_dist)
			return step
	return null

/proc/_archer_reposition_turf(mob/living/carbon/human/pawn, atom/target, obj/item/gun/ballistic/revolver/grenadelauncher/arcing_bow)
	var/turf/mark = get_turf(target)
	var/cur_dist = get_flat_dist(pawn, mark)
	var/toward = get_dir(pawn, mark) & ~(UP|DOWN)
	var/list/dirs = GLOB.alldirs.Copy()
	dirs -= toward
	dirs -= REVERSE_DIR(toward)
	shuffle_inplace(dirs)
	for(var/dir in dirs)
		var/turf/best = null
		var/turf/probe = get_turf(pawn)
		for(var/i in 1 to rand(2, 3))
			var/turf/next = get_step(probe, dir)
			if(!pawn.npc_can_stand(next))
				break
			best = next
			probe = next
		if(!best || get_flat_dist(best, mark) < cur_dist || !pawn.npc_in_shot_range(best, mark))
			continue
		if(arcing_bow && !pawn.npc_straight_shot(target, best) && !pawn.npc_arc_level(arcing_bow, target, best))
			continue
		return best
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

/mob/living/carbon/human/proc/npc_is_archer()
	var/datum/behavior_tree/node/selector/human_npc_tree/tree = ai_root?.possessed_tree
	return istype(tree) && tree.archer

/mob/living/carbon/human/proc/npc_draw_bow(obj/item/gun/ballistic/revolver/grenadelauncher/bow)
	var/datum/component/ai_inventory_manager/inventory = GetComponent(/datum/component/ai_inventory_manager)
	return inventory?.ready_launcher(bow)

/mob/living/carbon/human/proc/npc_put_bow_away()
	remove_movespeed_modifier(MOVESPEED_ID_CHARGING)
	ai_bb_clear(AIBLK_ARCHER_NPC_REPOSITION_TURF)
	for(var/obj/item/gun/ballistic/revolver/grenadelauncher/held in held_items)
		var/datum/component/ai_inventory_manager/inventory = GetComponent(/datum/component/ai_inventory_manager)
		inventory?.ready_melee()
		return

/mob/living/carbon/human/proc/npc_close_foe()
	var/mob/living/target = ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(isliving(target) && target.stat != DEAD && Adjacent(target))
		return target
	var/datum/targetting_datum/targetting = ai_bb_get(AIBLK_TARGETTING_DATUM)
	for(var/mob/living/near in range(1, src))
		if(near != src && near != target && targetting?.can_attack(src, near) && Adjacent(near) && npc_notices(near))
			return near
	if(!ai_bb_get(AIBLK_ARCHER_NPC_MELEEING) || !isliving(target) || target.stat == DEAD || get_dist(src, target) > ARCHER_NPC_MELEE_HOLD)
		return null
	var/turf/mark = get_turf(target)
	return (mark?.z == z && !npc_keeps_ground(mark)) ? target : null

/proc/_quiver_has_ammo(mob/living/carbon/human/pawn)
	for(var/obj/item/quiver/Q in pawn.get_equipped_items())
		if(length(Q.arrows))
			return TRUE
	return FALSE

/proc/_reload_crossbow(mob/living/carbon/human/pawn, obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/bow, atom/target)
	pawn.ai_hold_position()
	pawn.face_atom(target)
	if(!bow.cocked)
		if(!pawn.npc_is_cocking(bow))
			if(bow.cock_sound)
				playsound(pawn, bow.cock_sound, 100, FALSE)
			pawn.ai_bb_set(AIBLK_RELOADING, world.time + bow.get_npc_chargetime(pawn))
			pawn.ai_bb_set(AIBLK_RELOADING_TURF, pawn.loc)
			return FALSE
		if(world.time < pawn.ai_bb_get(AIBLK_RELOADING))
			return FALSE
		pawn.ai_bb_clear(AIBLK_RELOADING)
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

/proc/_loose_arrow(mob/living/carbon/human/pawn, atom/target, obj/item/gun/ballistic/revolver/grenadelauncher/bow, turf/locked_turf, arc_level = 0)
	var/atom/aim_at = target
	if(locked_turf)
		aim_at = pawn.get_ranged_lead_turf(target, locked_turf, bow.chambered?.BB?.speed) || target
	if(arc_level)
		var/turf/aim = get_turf(aim_at)
		if(prob(pawn.get_arc_scatter_chance()))
			aim_at = pawn.npc_wide_mark(aim, target, arc_level)
		else
			aim_at = pawn.npc_arc_mark(aim, arc_level) || pawn.npc_arc_mark(get_turf(target), arc_level) || target
	bow.npc_force_arc = !!arc_level
	var/bonus_spread = 0
	if(!HAS_TRAIT(pawn, TRAIT_CONJURED_SUMMON))
		bonus_spread = ARCHER_NPC_BASE_SPREAD + (max(0, ARCHER_NPC_SPREAD_BASELINE - pawn.STAPER) * ARCHER_NPC_SPREAD_PER_POINT)
	bow.process_fire(aim_at, pawn, TRUE, null, "", bonus_spread)
	bow.npc_force_arc = FALSE
