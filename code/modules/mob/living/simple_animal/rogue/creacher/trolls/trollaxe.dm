/mob/living/simple_animal/hostile/retaliate/rogue/troll/axe
	name = "troll skull-splitter"
	desc = "This one seems smarter than the rest... And its axe could cut a man in two."
	icon = 'icons/roguetown/mob/monster/trolls/troll_axe.dmi'
	perfect_butcher_results = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak/troll = 5,
		/obj/item/natural/hide = 5,
		/obj/item/natural/bundle/bone/full = 1,
		/obj/item/alch/sinew = 7,
		/obj/item/alch/horn = 2,
		/obj/item/alch/viscera = 3,
	)
	head_butcher = /obj/item/natural/head/troll/axe
	health = CAVETROLL_HEALTH * 1.1 // More health compared to normal troll
	maxHealth = CAVETROLL_HEALTH
	melee_damage_lower = 90 // More damage compared to the normal troll
	melee_damage_upper = 120
	base_intents = list(/datum/intent/simple/troll_axe)
	blunt_intent = /datum/intent/simple/troll_axe/haft
	attack_sound = list('sound/combat/wooshes/blunt/wooshhuge (1).ogg','sound/combat/wooshes/blunt/wooshhuge (2).ogg','sound/combat/wooshes/blunt/wooshhuge (3).ogg')
	loot = list(/obj/item/rogueweapon/stoneaxe/woodcut/troll)

/datum/intent/simple/troll_axe
	name = "troll axe"
	icon_state = "instrike"
	attack_verb = list("hacks at", "slashes", "chops", "crushes")
	animname = "chop"
	hitsound = "genchop"
	blade_class = BCLASS_CHOP
	chargetime = 20
	// [SURREALIS-EDIT] - VRCOMBAT
	// penfactor = PEN_NONE // SURREALIS-EDIT - ORIGINAL
	penfactor = 0
	// [/SURREALIS-EDIT]
	swingdelay = 3

/datum/intent/simple/troll_axe/haft
	name = "troll axe haft"
	attack_verb = list("bashes the haft of its axe into", "clubs", "batters")
	animname = "strike"
	blade_class = BCLASS_BLUNT
	hitsound = "punch_hard"
	item_d_type = "blunt"
