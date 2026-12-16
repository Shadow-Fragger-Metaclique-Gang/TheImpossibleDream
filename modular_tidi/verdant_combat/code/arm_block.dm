/mob/living
	var/arm_block_zone
	var/arm_block_time
	var/arm_block_attacker

/mob/living/proc/get_arm_block_zone(obj/item/clothing/gloves/roguetown/knuckles/knuckles)
	if(knuckles || HAS_TRAIT(src, TRAIT_CIVILIZEDBARBARIAN) || !iscarbon(src))
		return null
	var/mob/living/carbon/C = src
	var/first = (active_hand_index % 2 == 0) ? BODY_ZONE_R_ARM : BODY_ZONE_L_ARM
	var/second = (first == BODY_ZONE_R_ARM) ? BODY_ZONE_L_ARM : BODY_ZONE_R_ARM
	if(C.get_bodypart(first))
		return first
	if(C.get_bodypart(second))
		return second
	return null

/mob/living/proc/set_arm_block(zone, mob/living/attacker)
	arm_block_zone = zone
	arm_block_time = world.time
	arm_block_attacker = REF(attacker)

/mob/living/proc/consume_arm_block(mob/living/attacker)
	if(!arm_block_zone)
		return null
	var/zone = arm_block_zone
	arm_block_zone = null
	if(arm_block_time != world.time || arm_block_attacker != REF(attacker))
		return null
	return zone
