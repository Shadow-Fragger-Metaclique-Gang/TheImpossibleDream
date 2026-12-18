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

/mob/living/simple_animal/attack_damage()
	return rand(melee_damage_lower, melee_damage_upper)

/mob/living/carbon/human/attack_damage()
	return max(get_punch_dmg(), get_complex_damage(get_active_held_item(), src))
