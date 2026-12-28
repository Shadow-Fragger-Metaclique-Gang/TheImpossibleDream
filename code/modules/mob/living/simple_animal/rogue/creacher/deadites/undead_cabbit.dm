/mob/living/simple_animal/hostile/retaliate/rogue/mudcrab/cabbit/undead
	threat_point = THREAT_TRASH
	anatomy_type = /datum/anatomy/quadruped/undead
	bt_tree = /datum/behavior_tree/node/selector/undead_cabbit_tree
	move_base_delay = MOVEMENT_DELAY_SPD_23
	faction = list(FACTION_UNDEAD)

	icon = 'icons/roguetown/mob/monster/deadites/cabbit_undead.dmi'
	name = "deadite cabbit"
	desc = "What is that?! Why is it moving so fast? It's going for the throat! It's going for the throat!!!."
	icon_state = "cabbit"
	icon_living = "cabbit"
	icon_dead = "cabbit_dead"
	health = CABBIT_HEALTH_UNDEAD
	maxHealth = CABBIT_HEALTH_UNDEAD
	head_butcher = /obj/item/natural/head/cabbit/undead
	dodgetime = 1
	dodge_bonus = 8
	candodge = TRUE
	aggressive = 1
	cmode = 1
	melee_damage_upper = 12
	melee_damage_lower = 6
	base_intents = list(/datum/intent/simple/claw/cabbit_undead)

	butcher_results = list(/obj/item/reagent_containers/food/snacks/rogue/meat_rotten = 2,
							/obj/item/alch/sinew = 1,
							/obj/item/alch/bone = 1,
							/obj/item/natural/fur/rabbit = 1,
							/obj/item/natural/rabbitsfoot = 0,
							/obj/item/alch/viscera = 1)
	perfect_butcher_results = list(/obj/item/reagent_containers/food/snacks/rogue/meat_rotten = 3,
							/obj/item/alch/sinew = 1,
							/obj/item/alch/bone = 1,
							/obj/item/natural/fur/rabbit = 1,
							/obj/item/natural/rabbitsfoot = 1,
							/obj/item/alch/viscera = 2)

/mob/living/simple_animal/hostile/retaliate/rogue/mudcrab/cabbit/undead/Initialize(mapload)
	. = ..()
	AddComponent(/datum/component/ai_aggro_system)
	AddComponent(/datum/component/deadite, 15 MINUTES, "cabbit_downed", 1)

/datum/intent/simple/claw/cabbit_undead
	clickcd = CABBIT_UNDEAD_ATTACK_SPEED
	name = "razor claws"
	attack_verb = list("slices", "dices", "filets")
	// [SURREALIS-EDIT] - VRCOMBAT
	// penfactor = PEN_LIGHT // SURREALIS-EDIT - ORIGINAL
	penfactor = 1
	// [/SURREALIS-EDIT]
	blade_class = BCLASS_CUT
