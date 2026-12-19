/area/rogue/indoors/horde_lodge
	name = "The Last Lodge"
	icon_state = "tavern"
	ambientsounds = AMB_INGEN
	ambientnight = AMB_INGEN
	droning_sound = 'sound/silence.ogg'
	droning_sound_dusk = null
	droning_sound_night = null
	first_time_text = "THE LAST LODGE"

/area/rogue/outdoors/woods/horde_clearing
	name = "The Lodge Clearing"
	first_time_text = null
	converted_type = /area/rogue/indoors/shelter/woods/horde
	ambush_factions = null
	ambush_mobs = null
	threat_region = ""

/area/rogue/outdoors/woods/procedural/horde
	rivers_min = 1
	rivers_max = 2
	lakes_min = 4
	lakes_max = 7
	converted_type = /area/rogue/indoors/shelter/woods/horde
	ambush_factions = null
	ambush_mobs = null
	threat_region = ""

/area/rogue/indoors/shelter/woods/horde
	ambush_factions = null
	ambush_mobs = null
	threat_region = ""

/area/rogue/under/strata/horde
	name = "The Deep Rock"
	first_time_text = "THE DEEP ROCK"

/obj/effect/landmark/horde_objective
	name = "horde objective"
	icon_state = "x4"

/obj/effect/landmark/horde_objective/Initialize(mapload)
	. = ..()
	SShorde.objectives += get_turf(src)
	return INITIALIZE_HINT_QDEL

/obj/structure/closet/crate/chest/crate/horde_rations
	name = "ration crate"
	desc = "Whatever the last occupants could scrounge, packed in a hurry."
	var/list/rations = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/wolf = 2,
		/obj/item/reagent_containers/food/snacks/rogue/meat/spider = 2,
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak = 2,
		/obj/item/reagent_containers/food/snacks/rogue/egg = 3,
		/obj/item/reagent_containers/food/snacks/grown/potato/rogue = 4,
		/obj/item/reagent_containers/food/snacks/grown/vegetable/turnip = 4,
		/obj/item/reagent_containers/food/snacks/grown/onion/rogue = 3,
		/obj/item/reagent_containers/food/snacks/grown/oat = 4,
	)

/obj/structure/closet/crate/chest/crate/horde_rations/PopulateContents()
	for(var/ration_type in rations)
		for(var/i in 1 to rations[ration_type])
			new ration_type(src)

/obj/structure/closet/crate/chest/crate/horde_rations/provisions
	name = "provisions crate"
	desc = "Dried, salted and hard-baked stores, laid down for a long siege."
	rations = list(
		/obj/item/reagent_containers/food/snacks/rogue/crackerscooked = 4,
		/obj/item/reagent_containers/food/snacks/rogue/meat/coppiette = 3,
		/obj/item/reagent_containers/food/snacks/rogue/meat/salami = 2,
		/obj/item/reagent_containers/food/snacks/rogue/raisins = 2,
		/obj/item/reagent_containers/food/snacks/rogue/cheese = 2,
	)
