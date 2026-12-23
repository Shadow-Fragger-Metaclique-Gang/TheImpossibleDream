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

/mob/living/simple_animal/proc/quake_step()
	if(stat == DEAD || !isturf(loc) || throwing)
		return
	playsound(src, pick('sound/foley/footsteps/bigwalk (1).ogg', 'sound/foley/footsteps/bigwalk (2).ogg', 'sound/foley/footsteps/bigwalk (3).ogg', 'sound/foley/footsteps/bigwalk (4).ogg'), 100, TRUE, 6)
	for(var/mob/near as anything in GLOB.player_list)
		if(near.z == z && get_dist(near, src) <= quake_range)
			shake_camera(near, 2, 0.15)

/mob/living/simple_animal/dig_rock(turf/closed/mineral/rock)
	rock.take_damage(rock_damage, BRUTE)

/mob/living/carbon/human/attack_damage()
	return max(get_punch_dmg(), get_complex_damage(get_active_held_item(), src))
