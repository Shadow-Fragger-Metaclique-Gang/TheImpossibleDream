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

/mob/living/proc/bash_down(atom/barrier)
	if(isturf(barrier))
		var/turf/wall = barrier
		wall.take_damage(attack_damage(), BRUTE)
		return
	var/obj/thing = barrier
	thing.take_damage(attack_damage(), BRUTE)

/mob/living/proc/break_in(turf/blocked)
	var/atom/barrier = blocked.nav_barrier()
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

/mob/living/carbon/human/attack_damage()
	return max(get_punch_dmg(), get_complex_damage(get_active_held_item(), src))
