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
	trail_sides = list(SOUTH, EAST, WEST)
	var/balloon_inset_min = 20
	var/balloon_inset_max = 40
	rivers_min = 1
	rivers_max = 2
	lakes_min = 4
	lakes_max = 7
	dirt_type = /turf/open/floor/rogue/dirt/earth
	bank_type = /turf/open/floor/rogue/dirt/earth/bank
	rock_icon = 'icons/turf/smooth/walls/mineral_earth.dmi'
	converted_type = /area/rogue/indoors/shelter/woods/horde
	ambush_factions = null
	ambush_mobs = null
	threat_region = ""

/area/rogue/outdoors/woods/procedural/horde/generate_forest()
	. = ..()
	place_balloon()

/area/rogue/outdoors/woods/procedural/horde/proc/place_balloon()
	var/list/berths_by_side = list()
	for(var/turf/open/floor/track in src)
		if(!is_surface(track, /turf/open/floor/rogue/dirt/road))
			continue
		for(var/side in trail_sides)
			var/inset = (side == EAST) ? world.maxx - track.x : ((side == WEST) ? track.x - 1 : ((side == SOUTH) ? track.y - 1 : world.maxy - track.y))
			if(inset < balloon_inset_min || inset > balloon_inset_max)
				continue
			for(var/direction in GLOB.cardinals)
				var/turf/open/floor/beside = get_step(track, direction)
				if(istype(beside) && beside.loc == src && !is_surface(beside, /turf/open/floor/rogue/dirt/road) && !beside.is_flooded() && !beside.is_blocked_turf(TRUE))
					LAZYADD(berths_by_side["[side]"], beside)
	if(!length(berths_by_side))
		return
	new /obj/item/roguemachine/navigator/horde(pick(berths_by_side[pick(berths_by_side)]))

/obj/item/roguemachine/navigator/horde
	pay_taxes = FALSE
	pay_merchant_share = FALSE
	grants_passive_favor = FALSE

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

/obj/structure/closet/crate/chest/crate/horde_stores
	var/list/stock = list()

/obj/structure/closet/crate/chest/crate/horde_stores/PopulateContents()
	for(var/kind in stock)
		for(var/i in 1 to stock[kind])
			new kind(src)

/obj/structure/closet/crate/chest/crate/horde_stores/rations
	name = "ration crate"
	desc = "Whatever the last occupants could scrounge, packed in a hurry."
	stock = list(
		/obj/item/reagent_containers/food/snacks/rogue/meat/wolf = 2,
		/obj/item/reagent_containers/food/snacks/rogue/meat/spider = 2,
		/obj/item/reagent_containers/food/snacks/rogue/meat/steak = 2,
		/obj/item/reagent_containers/food/snacks/rogue/egg = 3,
		/obj/item/reagent_containers/food/snacks/grown/potato/rogue = 4,
		/obj/item/reagent_containers/food/snacks/grown/vegetable/turnip = 4,
		/obj/item/reagent_containers/food/snacks/grown/onion/rogue = 3,
		/obj/item/reagent_containers/food/snacks/grown/oat = 4,
	)

/obj/structure/closet/crate/chest/crate/horde_stores/rations/provisions
	name = "provisions crate"
	desc = "Dried, salted and hard-baked stores, laid down for a long siege."
	stock = list(
		/obj/item/reagent_containers/food/snacks/rogue/crackerscooked = 4,
		/obj/item/reagent_containers/food/snacks/rogue/meat/coppiette = 3,
		/obj/item/reagent_containers/food/snacks/rogue/meat/salami = 2,
		/obj/item/reagent_containers/food/snacks/rogue/raisins = 2,
		/obj/item/reagent_containers/food/snacks/rogue/cheese = 2,
	)

/obj/structure/closet/crate/chest/crate/horde_stores/lumber
	name = "lumber crate"
	desc = "Cut boards and logs, enough to patch a wall or two."
	stock = list(
		/obj/item/natural/wood/plank = 14,
		/obj/item/grown/log/tree/small = 6,
		/obj/item/grown/log/tree/stick = 6,
	)

/obj/structure/closet/crate/chest/crate/horde_stores/masonry
	name = "masonry crate"
	desc = "Dressed stone blocks and rubble for the mason."
	stock = list(
		/obj/item/natural/stoneblock = 12,
		/obj/item/natural/stone = 8,
	)

/obj/structure/closet/crate/chest/crate/horde_stores/workshop
	name = "workshop crate"
	desc = "Nails, repair kits and the tools to use them."
	stock = list(
		/obj/item/construction/nail = 8,
		/obj/item/construction/repairkit/structure = 2,
		/obj/item/rogueweapon/stoneaxe/woodcut = 1,
		/obj/item/rogueweapon/shovel = 1,
		/obj/item/rogueweapon/pick = 1,
		/obj/item/rope = 2,
	)

/obj/structure/closet/crate/chest/crate/horde_stores/sundries
	name = "sundries crate"
	desc = "Cloth, fibers, torches and other odds and ends."
	stock = list(
		/obj/item/natural/cloth = 8,
		/obj/item/natural/fibers = 8,
		/obj/item/flashlight/flare/torch = 4,
		/obj/item/needle = 1,
		/obj/item/flint = 1,
	)
