/obj
	var/fuel_dense = 0
	var/fuel_light = 0
	var/fuel_greasy = 0
	var/fuel_left = 1

/mob/living
	var/corpse_fuel = FIRE_CORPSE_FUEL

/obj/structure/table/wood
	fuel_dense = 30

/obj/structure/table/fine
	fuel_dense = 30

/obj/structure/table/finer
	fuel_dense = 30

/obj/structure/chair/wood
	fuel_dense = 12

/obj/structure/chair/bench
	fuel_dense = 15

/obj/structure/chair/stool
	fuel_dense = 8

/obj/structure/chair/stool/rogue/stone
	fuel_left = 0

/obj/structure/chair/comfy
	fuel_dense = 10
	fuel_light = 6

/obj/structure/bed
	fuel_dense = 15
	fuel_light = 10

/obj/structure/bed/rogue/bedroll
	fuel_dense = 0
	fuel_light = 8

/obj/structure/bookcase
	fuel_dense = 25
	fuel_light = 25

/obj/structure/rack
	fuel_dense = 12

/obj/structure/closet/crate
	fuel_dense = 30

/obj/structure/closet/crate/miningcar
	fuel_left = 0

/obj/structure/closet/crate/drawer
	fuel_dense = 25

/obj/structure/closet/crate/roguecloset
	fuel_dense = 40

/obj/structure/closet/crate/chest
	fuel_dense = 35

/obj/structure/closet/crate/chest/wicker
	fuel_dense = 0
	fuel_light = 12

/obj/structure/closet/crate/chest/gold
	fuel_left = 0

/obj/structure/closet/crate/chest/neu_iron
	fuel_left = 0

/obj/structure/mineral_door/wood
	fuel_dense = 35

/obj/structure/mineral_door/wood/donjon/stone
	fuel_left = 0

/obj/structure/stairs
	fuel_dense = 30

/obj/structure/stairs/stone
	fuel_left = 0

/obj/structure/stairs/fancy
	fuel_left = 0

/obj/structure/mineral_door/swing_door
	fuel_dense = 25

/obj/structure/roguewindow
	fuel_dense = 8

/obj/structure/roguewindow/openclose/reinforced
	fuel_left = 0

/obj/structure/barricade
	fuel_dense = 15

/obj/structure/fluff/railing/wood
	fuel_dense = 8

/obj/structure/fluff/railing/fence
	fuel_dense = 12

/obj/structure/fermentation_keg
	fuel_dense = 25

/obj/structure/handcart
	fuel_dense = 25

/obj/structure/roguetent
	fuel_light = 15

/obj/structure/curtain
	fuel_light = 5

/obj/structure/haybale
	fuel_light = 20

/obj/structure/flora
	fuel_light = 4

/obj/structure/flora/roguegrass/bush
	fuel_light = 8

/obj/structure/flora/newtree
	fuel_dense = 60
	fuel_light = 0

/obj/structure/flora/newbranch
	fuel_dense = 10
	fuel_light = 0

/obj/structure/flora/roguetree
	fuel_dense = 50
	fuel_light = 0

/obj/structure/flora/roguetree/stump
	fuel_dense = 25

/obj/item/clothing
	fuel_light = 3

/obj/item/bedsheet
	fuel_light = 3

/obj/item/book
	fuel_light = 4

/obj/item/paper
	fuel_light = 1

/obj/item/natural/cloth
	fuel_light = 1

/obj/item/natural/fibers
	fuel_light = 1

/obj/item/natural/feather
	fuel_light = 1

/obj/item/natural/wood/plank
	fuel_dense = 5

/obj/item/natural/bundle/plank
	fuel_dense = 20

/obj/item/grown/log/tree
	fuel_dense = 20

/obj/item/grown/log/tree/small
	fuel_dense = 10

/obj/item/grown/log/tree/stick
	fuel_dense = 2

/obj/item/grown/log/tree/stake
	fuel_dense = 2

/obj/item/flashlight
	fuel_left = 0

/obj/item/organ
	fuel_greasy = 3

/obj/item/reagent_containers/food/snacks/rogue/meat
	fuel_greasy = 6

/obj/item/reagent_containers/food/snacks/fat
	fuel_greasy = 8

/obj/item/reagent_containers/food/snacks/tallow
	fuel_greasy = 8

/obj/structure/fermentation_keg/distiller
	fuel_dense = 0

/obj/structure/flora/hotspring_rocks
	fuel_left = 0

/obj/structure/flora/rogueshroom/happy/metal
	fuel_left = 0

/obj/structure/flora/tree
	fuel_dense = 60
	fuel_light = 0

/obj/structure/flora/sakura
	fuel_dense = 60
	fuel_light = 0

/obj/structure/flora/stump
	fuel_dense = 25
	fuel_light = 0

/obj/structure/bed/rogue/shit
	fuel_dense = 0
	fuel_light = 15

/obj/structure/apiary
	fuel_dense = 20

/obj/structure/artificer_table
	fuel_dense = 30

/obj/structure/table/vtable
	fuel_dense = 30

/obj/structure/composter
	fuel_dense = 15

/obj/structure/chessboard
	fuel_dense = 5

/obj/structure/globe
	fuel_dense = 8

/obj/structure/mannequin
	fuel_dense = 10

/obj/structure/pillory
	fuel_dense = 20

/obj/structure/guillotine
	fuel_dense = 25

/obj/structure/bondage/gloryhole
	fuel_dense = 20

/obj/structure/bondage/torture_table
	fuel_dense = 25

/obj/structure/bondage/x_pillory
	fuel_dense = 20

/obj/structure/plough
	fuel_dense = 20

/obj/structure/target_stake
	fuel_dense = 12

/obj/structure/windmill
	fuel_dense = 60

/obj/structure/tent_wall
	fuel_light = 15

/obj/structure/closet/burial_shroud
	fuel_light = 3

/obj/structure/bearpelt
	fuel_light = 6

/obj/structure/bobcatpelt
	fuel_light = 4

/obj/structure/foxpelt
	fuel_light = 4

/obj/structure/giantfur
	fuel_light = 6

/obj/structure/rogue/trophy/deer
	fuel_dense = 5
	fuel_light = 3

/obj/structure/noose
	fuel_light = 1

/obj/structure/spider/cocoon
	fuel_light = 4

/obj/structure/wild_plant
	fuel_light = 2

/obj/structure/fluff/railing/corner
	fuel_dense = 8

/obj/structure/fluff/clock
	fuel_dense = 15

/obj/structure/fluff/customsign
	fuel_dense = 8

/obj/structure/fluff/sign
	fuel_dense = 8

/obj/structure/fluff/signage
	fuel_dense = 8

/obj/structure/fluff/headstake
	fuel_dense = 4

/obj/structure/fluff/nest
	fuel_light = 5

/obj/structure/fluff/paper
	fuel_light = 4

/obj/structure/fluff/pillow
	fuel_light = 5

/obj/structure/fluff/statue/scare
	fuel_dense = 4
	fuel_light = 8

/obj/structure/fluff/statue/tdummy
	fuel_dense = 4
	fuel_light = 10

/obj/structure/fluff/psycross/crafted
	fuel_dense = 15

/obj/structure/fluff/psycross/astrata
	fuel_dense = 15

/obj/structure/fluff/psycross/astrata/golden
	fuel_left = 0

/obj/structure/fluff/psycross/astrata/stone
	fuel_left = 0

/obj/structure/fluff/psycross/psycrucifix
	fuel_dense = 15

/obj/structure/fluff/psycross/psycrucifix/silver
	fuel_left = 0

/obj/structure/fluff/psycross/psycrucifix/stone
	fuel_left = 0

/obj/machinery/loom
	fuel_dense = 15

/obj/machinery/tanningrack
	fuel_dense = 10

/obj/item/chair/rogue
	fuel_dense = 12

/obj/item/chair/stool/bar/rogue
	fuel_dense = 8

/obj/item/chair/stool/bar/rogue/stone
	fuel_left = 0

/obj/item/carvedwood
	fuel_dense = 2

/obj/item/gun/ballistic/revolver/grenadelauncher/bow
	fuel_dense = 3

/obj/item/rogue/instrument
	fuel_dense = 4

/obj/item/rogue/instrument/guitar/jade_guitar
	fuel_left = 0

/obj/item/rogue/instrument/vocals
	fuel_left = 0

/obj/item/rogue/painting
	fuel_dense = 1
	fuel_light = 2

/obj/item/candle
	fuel_greasy = 2

/obj/item/candle/candlestick
	fuel_left = 0

/obj/item/candle/infinite
	fuel_left = 0

/obj/proc/solid_fuel()
	. = fuel_dense + fuel_light + fuel_greasy
	if(. || !(resistance_flags & FLAMMABLE))
		return
	if(isitem(src))
		fuel_light = clamp(round(max_integrity / 60), 1, 5)
		return fuel_light
	fuel_dense = clamp(round(max_integrity / 15), 4, 30)
	return fuel_dense

/obj/proc/burn_fuel(fraction)
	fuel_left -= fraction
	if(fuel_left < 0.01)
		fuel_left = 0
	take_damage(CEILING(fraction * max_integrity, 1), BURN, "fire", FALSE, null, 100)
	if(!fuel_left && !QDELETED(src) && !obj_destroyed)
		obj_destruction("fire")

/datum/reagents/proc/flammable_volume()
	. = 0
	for(var/datum/reagent/R as anything in reagent_list)
		if(reagent_is_flammable(R.type))
			. += R.volume

/datum/reagents/proc/burn_volume(amount)
	var/total = flammable_volume()
	if(total <= 0)
		return
	var/share = min(amount / total, 1)
	for(var/datum/reagent/R as anything in reagent_list.Copy())
		if(reagent_is_flammable(R.type))
			remove_reagent(R.type, R.volume * share)

/turf/proc/fire_survey(list/rows)
	var/dense = 0
	var/light = 0
	var/volatile = 0
	var/greasy = 0
	for(var/obj/O in src)
		if(!OBJECT_BURNS(O))
			continue
		if(O.solid_fuel())
			dense += O.fuel_dense * O.fuel_left
			light += O.fuel_light * O.fuel_left
			greasy += O.fuel_greasy * O.fuel_left
		if(O.reagents?.total_volume)
			volatile += min(O.reagents.flammable_volume() * FIRE_REAGENT_FUEL, FIRE_REAGENT_FUEL_MAX)
	for(var/mob/living/L in src)
		if(L.stat == DEAD && L.corpse_fuel > 0 && !HAS_TRAIT(L, TRAIT_NOFIRE))
			greasy += L.corpse_fuel
	rows += list(x, y, z, dense, light, volatile, greasy)

/turf/proc/burn_contents(dense, light, volatile, greasy)
	var/level = SSfire.active_fire_turfs[src]
	var/share
	for(var/obj/O in src)
		if(QDELETED(O) || istype(O, /obj/effect/hotspot))
			continue
		var/burns = OBJECT_BURNS(O)
		if(burns && volatile > 0 && O.reagents?.total_volume)
			share = min(volatile, O.reagents.flammable_volume() * FIRE_REAGENT_FUEL, FIRE_REAGENT_FUEL_MAX)
			if(share > 0)
				volatile -= share
				O.reagents.burn_volume(share / FIRE_REAGENT_FUEL)
		var/fuel = burns && O.solid_fuel()
		if(!fuel)
			if(level)
				O.fire_act(FIRE_OBJECT_TEMPERATURE * level)
			continue
		var/burned = 0
		if(dense > 0 && O.fuel_dense)
			share = min(dense, O.fuel_dense * O.fuel_left)
			dense -= share
			burned += share
		if(light > 0 && O.fuel_light)
			share = min(light, O.fuel_light * O.fuel_left)
			light -= share
			burned += share
		if(greasy > 0 && O.fuel_greasy)
			share = min(greasy, O.fuel_greasy * O.fuel_left)
			greasy -= share
			burned += share
		burned /= fuel
		if(!level && burned < O.fuel_left && O.fuel_left - burned <= FIRE_CHARRED && (burned || O.fuel_left < 1))
			burned = O.fuel_left
		if(burned > 0)
			O.burn_fuel(burned)
	if(greasy <= 0)
		return
	for(var/mob/living/L in src)
		if(L.stat != DEAD || L.corpse_fuel <= 0 || HAS_TRAIT(L, TRAIT_NOFIRE))
			continue
		share = min(greasy, L.corpse_fuel)
		greasy -= share
		L.corpse_fuel -= share
		L.adjustFireLoss(share * FIRE_CORPSE_DAMAGE)

/turf/proc/has_fire_fuel()
	if(burn_power > 0)
		return TRUE
	for(var/obj/O in src)
		if(OBJECT_BURNS(O) && (O.solid_fuel() || O.reagents?.flammable_volume()))
			return TRUE
	for(var/mob/living/L in src)
		if(L.stat == DEAD && L.corpse_fuel > 0 && !HAS_TRAIT(L, TRAIT_NOFIRE))
			return TRUE
	return FALSE

/turf/proc/fire_catch_chance(lights_objects = FALSE)
	if(liquid_douse_depth())
		return 0
	var/chance = burn_power > 0 ? clamp(spread_chance, 0, FIRE_MAX_SPREAD) : 0
	if(lights_objects)
		for(var/obj/O in src)
			if(OBJECT_BURNS(O) && O.solid_fuel())
				chance = max(chance, O.fuel_light ? FIRE_CATCH_LIGHT : (O.fuel_dense ? FIRE_CATCH_DENSE : FIRE_CATCH_GREASY))
	if(SSfire.last_rain && fire_exposed())
		chance /= 2
	return chance
