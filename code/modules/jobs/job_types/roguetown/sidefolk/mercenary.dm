/datum/advclass/mercenary/New()
	. = ..()
	LAZYOR(traits_applied, TRAIT_STEELHEARTED)

/datum/advclass/mercenary/post_equip(mob/living/carbon/human/H)
	. = ..()
	statue_post_equip(H)

/datum/mind/proc/is_mercenary()
	return assigned_role == "Adventurer" && istype(picked_advclass, /datum/advclass/mercenary)
