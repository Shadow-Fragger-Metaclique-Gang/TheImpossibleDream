/datum/supply_pack/rogue/mercenaries
	group = "Mercenaries"
	crate_name = "merchant guild's crate"
	crate_type = /obj/structure/closet/crate/chest/merchant

/datum/supply_pack/rogue/mercenaries/on_sale()
	return SShorde.enabled

/datum/supply_pack/rogue/mercenaries/man_at_arms
	name = "Man-at-Arms"
	cost = 120
	contains = list(/mob/living/carbon/human/species/human/northern/hired/man_at_arms)

/datum/supply_pack/rogue/mercenaries/bowman
	name = "Bowman"
	cost = 140
	contains = list(/mob/living/carbon/human/species/human/northern/hired/marksman/bowman)

/datum/supply_pack/rogue/mercenaries/crossbowman
	name = "Crossbowman"
	cost = 160
	contains = list(/mob/living/carbon/human/species/human/northern/hired/marksman/crossbowman)

/datum/supply_pack/rogue/mercenaries/knight
	name = "Knight"
	cost = 300
	contains = list(/mob/living/carbon/human/species/human/northern/hired/knight)
