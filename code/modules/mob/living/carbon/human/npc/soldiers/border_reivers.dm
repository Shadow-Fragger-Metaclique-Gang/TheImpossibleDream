/mob/living/carbon/human/species/human/northern/border_reiver/
	gm_hidden = TRUE
	bt_tree = /datum/behavior_tree/node/selector/human_npc_tree
	faction = list(FACTION_REIVER)
	ambushable = FALSE
	cmode = 1
	setparrytime = 30
	a_intent = INTENT_HELP
	d_intent = INTENT_PARRY
	possible_mmb_intents = list(INTENT_BITE, INTENT_JUMP, INTENT_KICK, INTENT_SPECIAL)

/mob/living/carbon/human/species/human/northern/border_reiver/lowgear
	gm_hidden = FALSE
	npc_archetype = /datum/npc_archetype/border_reiver/lowgear

/mob/living/carbon/human/species/human/northern/border_reiver/lowgear/ambush

/mob/living/carbon/human/species/human/northern/border_reiver/midgear
	gm_hidden = FALSE
	npc_archetype = /datum/npc_archetype/border_reiver/midgear

/mob/living/carbon/human/species/human/northern/border_reiver/midgear/ambush

/mob/living/carbon/human/species/human/northern/border_reiver/highgear
	gm_hidden = FALSE
	npc_archetype = /datum/npc_archetype/border_reiver/highgear

/mob/living/carbon/human/species/human/northern/border_reiver/highgear/ambush

/mob/living/carbon/human/species/human/northern/border_reiver/crossbowman
	gm_hidden = FALSE
	npc_archetype = /datum/npc_archetype/border_reiver/crossbowman

/mob/living/carbon/human/species/human/northern/border_reiver/lancer
	gm_hidden = FALSE
	npc_archetype = /datum/npc_archetype/border_reiver/rider/lancer

/mob/living/carbon/human/species/human/northern/border_reiver/sabre_rider
	gm_hidden = FALSE
	npc_archetype = /datum/npc_archetype/border_reiver/rider/sabre
