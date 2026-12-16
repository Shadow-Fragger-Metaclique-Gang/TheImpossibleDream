/datum/wound/fracture
	bleed_rate = 0

/datum/wound/fracture/head/brain
	bleed_rate = 0

/datum/wound/fracture/mouth
	bleed_rate = 0

/datum/wound/fracture/chest
	bleed_rate = 0

/datum/wound/fracture/groin
	bleed_rate = 0

/datum/wound/fracture/on_bodypart_gain(obj/item/bodypart/affected)
	. = ..()
	if(istype(src, /datum/wound/fracture/no_bleed) || !prob(OPEN_FRACTURE_CHANCE))
		return
	affected.add_wound(/datum/wound/puncture)
