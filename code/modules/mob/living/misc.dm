/mob/proc/food_tempted(/obj/item/W, mob/user)
	return

/mob/proc/taunted(mob/user)
	return

/mob/proc/shood(mob/user)
	return

/mob/proc/beckoned(mob/user)
	return

/mob/proc/get_punch_dmg()
	return

/mob/living/proc/attack_damage()
	return get_punch_dmg()

/mob/living/proc/breach_damage()
	return attack_damage()

/mob/living/proc/rock_digger()
	return FALSE

/mob/living/proc/digs_rock()
	return FALSE

/mob/living/proc/smashes_walls()
	return FALSE

/mob/living/proc/breach_pace()
	return 0

/mob/living/proc/breaks_in()
	return ai_root?.short_sighted || smashes_walls()

/mob/living/proc/dig_rock(turf/closed/mineral/rock)
	return

/mob/living/proc/bash_down(atom/barrier)
	if(isturf(barrier))
		var/turf/wall = barrier
		if(wall.nav_breakable())
			wall.take_damage(breach_damage(), BRUTE)
		else
			dig_rock(wall)
		return
	var/obj/thing = barrier
	thing.take_damage(breach_damage(), BRUTE)

/mob/living/proc/break_in(turf/blocked)
	var/atom/barrier = blocked.nav_barrier(src)
	if(!barrier)
		return FALSE
	if(world.time < next_door_bash)
		return TRUE
	next_door_bash = world.time + 2 SECONDS
	face_atom(barrier)
	do_attack_animation(barrier)
	visible_message(span_warning("[src] bashes into [barrier]!"))
	bash_down(barrier)
	return TRUE

/mob/living/proc/weakest_wall(turf/wanted)
	if(!wanted.nav_breakable())
		return wanted
	var/turf/weakest = wanted
	for(var/direction in GLOB.alldirs)
		var/turf/near = get_step(src, direction)
		if(near?.density && near.nav_breakable() && near.turf_integrity < weakest.turf_integrity && Adjacent(near))
			weakest = near
	return weakest

/mob/living/proc/way_in_beside(turf/wall)
	var/turf/hold = loc
	var/facing = get_dir(hold, wall)
	return hold.way_in_beside(facing, turn(facing, 90)) || hold.way_in_beside(facing, turn(facing, -90))

/turf/proc/way_in_beside(facing, side)
	var/turf/near = get_step(src, side)
	var/turf/beside = near && get_step(near, facing)
	if(!beside || beside.density || isopenspace(beside) || beside.is_blocked_turf(TRUE))
		return FALSE
	if(!isopenspace(near))
		return !near.density
	var/turf/under = GET_TURF_BELOW(near)
	return under?.pit_rim(facing) == beside

/mob/living/proc/npc_let_go()
	var/turf/open/transparent/openspace/hold = loc
	if(istype(hold))
		INVOKE_ASYNC(src, PROC_REF(npc_climb_down), hold)

/mob/living/proc/npc_climb_down(turf/open/transparent/openspace/hold)
	hold.climb_down(src)
	clear_ai_path()

/mob/living/simple_animal/attack_damage()
	return rand(melee_damage_lower, melee_damage_upper)

/mob/living/simple_animal/breach_damage()
	return max(attack_damage(), wall_damage)

/mob/living/simple_animal/rock_digger()
	return rock_damage > 0 && !tame

/mob/living/simple_animal/digs_rock()
	return rock_digger() && (ai_root?.short_sighted || npc_aggroed())

/mob/living/simple_animal/smashes_walls()
	return wall_damage > 0 && !tame && (ai_root?.short_sighted || npc_aggroed())

/mob/living/simple_animal/breach_pace()
	return npc_aggroed() ? breach_speed : 0

/mob/living/simple_animal/proc/choose_strike(mob/living/carbon/human/victim, obj/item/bodypart/affecting, damage)
	if(!blunt_intent)
		return a_intent
	if(!blunt_strike)
		blunt_strike = new blunt_intent(src)
	if(victim.expected_harm(affecting, "blunt", damage, strike_penetration(blunt_strike, "blunt")) > victim.expected_harm(affecting, d_type, damage, strike_penetration(a_intent, d_type)))
		return blunt_strike
	return a_intent

/mob/living/simple_animal/proc/strike_damage_type(datum/intent/strike)
	return (blunt_strike && strike == blunt_strike) ? "blunt" : d_type

/mob/living/simple_animal/proc/strike_penetration(datum/intent/strike, damage_type)
	if(!blunt_intent)
		return damage_type == "blunt" ? 0 : armor_penetration
	if(strike.never_penetrates)
		return 0
	var/penetration = damage_type == "blunt" ? BLUNT_DEFAULT_PENFACTOR : armor_penetration + strike.penfactor
	return max(penetration + (STASTR - 10) * STR_PEN_FACTOR, 0)

/mob/living/simple_animal/proc/quake_step()
	SIGNAL_HANDLER
	if(stat == DEAD || !isturf(loc) || throwing || (movement_type & (FLYING|FLOATING)))
		return
	playsound(src, pick('sound/foley/footsteps/bigwalk (1).ogg', 'sound/foley/footsteps/bigwalk (2).ogg', 'sound/foley/footsteps/bigwalk (3).ogg', 'sound/foley/footsteps/bigwalk (4).ogg'), 100, TRUE, 6)
	for(var/mob/near as anything in GLOB.player_list)
		if(near.z == z && get_dist(near, src) <= quake_range)
			shake_camera(near, 2, 0.15)

/mob/living/simple_animal/dig_rock(turf/closed/mineral/rock)
	rock.take_damage(rock_damage, BRUTE)

/mob/living/carbon/human/attack_damage()
	return max(get_punch_dmg(), get_complex_damage(get_active_held_item(), src))
